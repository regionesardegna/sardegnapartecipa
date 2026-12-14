# frozen_string_literal: true

require "rails_helper"
require "omniauth/strategies/spid_saml"

RSpec.describe OmniAuth::Strategies::SpidSaml do
  subject(:strategy) { described_class.new(nil) }

  describe "logout avviato dal servizio" do
    let(:settings) { double("impostazioni") }
    let(:logout_url) { "https://idp.example.org/logout?SAMLRequest=request" }

    before do
      allow(strategy).to receive(:with_auth_settings).and_yield(settings)
      allow(strategy).to receive(:generate_logout_request).with(settings).and_return(logout_url)
    end

    it "usa attualmente il redirect standard anche per una richiesta non firmata" do
      expect(strategy).to receive(:redirect).with(logout_url).and_return(:redirect)
      expect(strategy).not_to receive(:redirect_to)

      expect(strategy.send(:other_phase_for_spslo)).to eq(:redirect)
    end

    it "prepara un modulo POST per una richiesta senza firma nell'URL" do
      message = OneLogin::RubySaml::SamlMessage.new
      xml = "<LogoutRequest>esempio</LogoutRequest>"
      encoded = message.send(:encode, message.send(:deflate, xml))
      url = "https://idp.example.org/logout?SAMLRequest=#{CGI.escape(encoded)}&RelayState=%2F"

      status, headers, body = strategy.send(:redirect_to, url)
      form = Nokogiri::HTML(body.join).at_css("form")

      expect(status).to eq(200)
      expect(headers["Content-Type"]).to include("text/html")
      expect(form["method"]).to eq("post")
      expect(form["action"]).to eq("https://idp.example.org/logout")
      expect(Base64.decode64(form.at_css('input[name="SAMLRequest"]')["value"])).to eq(xml)
      expect(form.at_css('input[name="RelayState"]')["value"]).to eq("/")
    end

    it "usa il redirect quando la firma è presente nell'URL" do
      url = "#{logout_url}&Signature=firma"

      status, headers, = strategy.send(:redirect_to, url)

      expect(status).to eq(302)
      expect(headers["location"] || headers["Location"]).to eq(url)
    end
  end

  describe "correlazione del logout" do
    let(:session_data) { { "#{strategy.options.name}-uid" => "utente", "#{strategy.options.name}-index" => "indice" }.with_indifferent_access }
    let(:settings) { OneLogin::RubySaml::Settings.new }
    let(:logout_request) { double("richiesta", uuid: "richiesta-originale") }

    before do
      allow(strategy).to receive(:session).and_return(session_data)
      allow(Decidim::SpidCie::Logoutrequest).to receive(:new).and_return(logout_request)
      allow(logout_request).to receive(:create).and_return("url")
    end

    it "salva l'identificativo e usa i dati della sessione nella richiesta" do
      expect(logout_request).to receive(:create).with(settings, RelayState: "/").and_return("url")

      expect(strategy.send(:generate_logout_request, settings)).to eq("url")
      expect(session_data["saml_transaction_id"]).to eq("richiesta-originale")
      expect(settings.name_identifier_value).to eq("utente")
      expect(settings.sessionindex).to eq("indice")
    end

    it "passa l'identificativo salvato alla validazione e lo elimina dopo il successo" do
      strategy.send(:generate_logout_request, settings)
      response = double("risposta", validate: true)
      allow(response).to receive(:soft=)
      allow(strategy).to receive(:request).and_return(double(params: { "SAMLResponse" => "risposta", "RelayState" => "/" }))
      allow(strategy).to receive(:with_auth_settings).and_yield(settings)
      allow(strategy).to receive(:redirect).and_return(:redirect)
      expect(Decidim::SpidCie::Logoutresponse).to receive(:new)
        .with("risposta", settings, matches_request_id: "richiesta-originale").and_return(response)

      expect(strategy.send(:other_phase_for_slo)).to eq(:redirect)
      expect(session_data).not_to have_key("saml_transaction_id")
    end
  end

  describe "selezione dell'identity provider" do
    let(:session_data) { {} }
    let(:request_params) { {} }

    before do
      allow(strategy).to receive(:session).and_return(session_data)
      allow(strategy).to receive(:request).and_return(double(params: request_params))
    end

    it "legge il provider dalla sessione corrente con chiave stringa" do
      session_data[:"#{strategy.options.name}-params"] = { "idp" => "provider" }

      expect(strategy.send(:current_idp)).to eq("provider")
    end

    it "non legge attualmente il provider dalla sessione corrente con chiave simbolo" do
      session_data[:"#{strategy.options.name}-params"] = { idp: "provider" }

      expect(strategy.send(:current_idp)).to be_nil
    end

    it "non legge attualmente il provider dalla sessione legacy" do
      session_data[:"#{strategy.options.name}_spid_sso_params"] = { "sso" => { "idp" => "provider" } }

      expect(strategy.send(:current_idp)).to be_nil
    end
  end

  describe "gestione della risposta SAML" do
    let(:session_data) { {} }
    let(:settings) { double("impostazioni") }
    let(:saml_response) { double("risposta", is_valid?: true, name_id: "identificativo", attributes: {}, sessionindex: "indice", in_response_to: nil, response_id: nil) }

    before do
      allow(strategy).to receive(:session).and_return(session_data)
      allow(Decidim::SpidCie::Response).to receive(:new).and_return(saml_response)
    end

    it "usa i parametri della sessione corrente e salva l'indice" do
      params = { "uuid" => "transazione" }
      session_data[:"#{strategy.options.name}-params"] = params

      expect(Decidim::SpidCie::Response).to receive(:new).with("risposta", { settings: settings }, params).and_return(saml_response)
      strategy.send(:handle_response, "risposta", {}, settings)

      expect(session_data[:"#{strategy.options.name}-index"]).to eq("indice")
    end

    it "espone nell'auth hash l'identificativo della risposta e l'indice di sessione" do
      allow(saml_response).to receive(:in_response_to).and_return("richiesta")
      session_data["saml_transaction_id"] = "sessione"
      strategy.send(:handle_response, "risposta", {}, settings)

      expect(strategy.auth_hash.extra.saml_transaction_id).to eq("richiesta")
      expect(strategy.auth_hash.extra.session_index).to eq("indice")
    end

    it "usa l'identificativo in sessione quando la risposta non lo contiene" do
      session_data["saml_transaction_id"] = "sessione"
      strategy.send(:handle_response, "risposta", {}, settings)

      expect(strategy.auth_hash.extra.saml_transaction_id).to eq("sessione")
    end

    it "preferisce l'identificativo della risposta ai dati della sessione" do
      allow(saml_response).to receive(:response_id).and_return("risposta-id")
      session_data[:"#{strategy.options.name}-params"] = { "uuid" => "richiesta-id" }
      session_data["saml_transaction_id"] = "sessione"

      strategy.send(:handle_response, "risposta", {}, settings)

      expect(strategy.auth_hash.extra.saml_transaction_id).to eq("risposta-id")
    end

    it "usa l'identificativo della richiesta prima di quello generico in sessione" do
      session_data[:"#{strategy.options.name}-params"] = { "uuid" => "richiesta-id" }
      session_data["saml_transaction_id"] = "sessione"

      strategy.send(:handle_response, "risposta", {}, settings)

      expect(strategy.auth_hash.extra.saml_transaction_id).to eq("richiesta-id")
    end

    it "non usa attualmente i parametri della sessione legacy" do
      session_data[:"#{strategy.options.name}_spid_sso_params"] = { "uuid" => "transazione" }

      expect(Decidim::SpidCie::Response).to receive(:new).with("risposta", { settings: settings }, nil).and_return(saml_response)
      strategy.send(:handle_response, "risposta", {}, settings)
    end
  end
end
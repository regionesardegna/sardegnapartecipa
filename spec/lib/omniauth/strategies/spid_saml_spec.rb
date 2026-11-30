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
    let(:saml_response) { double("risposta", is_valid?: true, name_id: "identificativo", attributes: {}, sessionindex: "indice") }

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

    it "non usa attualmente i parametri della sessione legacy" do
      session_data[:"#{strategy.options.name}_spid_sso_params"] = { "uuid" => "transazione" }

      expect(Decidim::SpidCie::Response).to receive(:new).with("risposta", { settings: settings }, nil).and_return(saml_response)
      strategy.send(:handle_response, "risposta", {}, settings)
    end
  end
end
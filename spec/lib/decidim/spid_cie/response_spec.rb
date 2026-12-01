# frozen_string_literal: true

require "rails_helper"
require "decidim/spid_cie/response"

RSpec.describe Decidim::SpidCie::Response do
  subject(:response) { described_class.allocate }

  before do
    allow(response).to receive(:append_error)
    allow(response).to receive(:extract_value) { |path| values[path] }
  end

  describe "configurazione dell'URL ACS" do
    let(:url) { "https://example.org/acs" }
    let(:values) do
      {
        "/p:Response/a:Assertion//a:SubjectConfirmation/a:SubjectConfirmationData/@Recipient" => url,
        "/p:Response/a:Assertion//a:SubjectConfirmation/a:SubjectConfirmationData/@InResponseTo" => "transazione",
        "/p:Response/a:Assertion//a:SubjectConfirmation/a:SubjectConfirmationData/@NotOnOrAfter" => "2030-01-01T00:00:00Z"
      }
    end

    before do
      allow(response).to receive(:settings).and_return(settings)
      allow(response).to receive(:destination).and_return(url)
      allow(response).to receive(:options).and_return({})
      response.instance_variable_set(:@params, { "uuid" => "transazione" })
    end

    context "con servizi consumer vuoti" do
      let(:settings) { Struct.new(:consumer_services, :assertion_consumer_service_url).new([], url) }

      it "verifica la destinazione usando l'URL ACS" do
        expect(response.validate_destination).to be(true)
      end

      it "verifica la conferma del soggetto usando l'URL ACS" do
        expect(response.assertion_subject_confirmation).to be(true)
      end
    end

    context "con impostazioni prive di consumer_services" do
      let(:settings) { Struct.new(:assertion_consumer_service_url).new(url) }

      it "solleva attualmente un errore nella verifica della destinazione" do
        expect { response.validate_destination }.to raise_error(NoMethodError, /consumer_services/)
      end

      it "solleva attualmente un errore nella conferma del soggetto" do
        expect { response.assertion_subject_confirmation }.to raise_error(NoMethodError, /consumer_services/)
      end
    end
  end

  describe "formato degli issuer" do
    let(:values) do
      {
        "/p:Response/a:Issuer/@Format" => response_format,
        "/p:Response/a:Assertion/a:Issuer/@Format" => assertion_format
      }
    end
    let(:response_format) { nil }
    let(:assertion_format) { nil }

    it "accetta entrambi i formati assenti per la compatibilità locale" do
      expect(response.format_issuers).to be(true)
    end

    context "con entrambi i formati entity" do
      let(:response_format) { "urn:oasis:names:tc:SAML:2.0:nameid-format:entity" }
      let(:assertion_format) { response_format }

      it "accetta la risposta" do
        expect(response.format_issuers).to be(true)
      end
    end

    context "con un formato response non conforme" do
      let(:response_format) { "non valido" }

      it "rifiuta la risposta" do
        expect(response.format_issuers).to be(false)
      end
    end

    context "con un formato assertion non conforme" do
      let(:assertion_format) { "non valido" }

      it "rifiuta la risposta" do
        expect(response.format_issuers).to be(false)
      end
    end
  end

  describe "formato del NameID" do
    let(:name_id) { "identificativo" }
    let(:qualifier) { "provider" }
    let(:values) do
      {
        "/p:Response/a:Assertion//a:NameID/text()" => name_id,
        "/p:Response/a:Assertion//a:NameID/@Format" => format,
        "/p:Response/a:Assertion//a:NameID/@NameQualifier" => qualifier
      }
    end

    ["urn:oasis:names:tc:SAML:2.0:nameid-format:transient", "urn:oasis:names:tc:SAML:1.1:nameid-format:unspecified"].each do |allowed_format|
      context "con formato #{allowed_format}" do
        let(:format) { allowed_format }

        it "accetta il NameID" do
          expect(response.assertion_name_id).to be(true)
        end
      end
    end

    context "con formato non previsto" do
      let(:format) { "non valido" }

      it "rifiuta il NameID" do
        expect(response.assertion_name_id).to be(false)
      end
    end

    context "con identificativo vuoto" do
      let(:format) { "urn:oasis:names:tc:SAML:1.1:nameid-format:unspecified" }
      let(:name_id) { "  " }

      it "rifiuta il NameID" do
        expect(response.assertion_name_id).to be(false)
      end
    end

    context "senza NameQualifier" do
      let(:format) { "urn:oasis:names:tc:SAML:1.1:nameid-format:unspecified" }
      let(:qualifier) { nil }

      it "rifiuta il NameID" do
        expect(response.assertion_name_id).to be(false)
      end
    end
  end

  describe "livello di autenticazione" do
    let(:values) do
      { "/p:Response/a:Assertion/a:AuthnStatement/a:AuthnContext/a:AuthnContextClassRef" => double(get_text: "https://www.spid.gov.it/SpidL1") }
    end
    let(:settings) { double(authn_context: "https://www.spid.gov.it/SpidL", spid_level: 2, cie_level: cie_level) }

    before { allow(response).to receive(:settings).and_return(settings) }

    context "con livello SPID insufficiente e senza livello CIE" do
      let(:cie_level) { nil }

      it "rifiuta la risposta" do
        expect(response.check_authn_context_class_ref).to be(false)
      end
    end

    context "con livello SPID insufficiente e livello CIE configurato" do
      let(:cie_level) { 2 }

      it "accetta attualmente la risposta nonostante il livello insufficiente" do
        expect(response.check_authn_context_class_ref).to be(true)
      end
    end
  end
end
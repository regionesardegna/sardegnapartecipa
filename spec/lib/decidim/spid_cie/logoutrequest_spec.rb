# frozen_string_literal: true

require "rails_helper"
require "decidim/spid_cie/logoutrequest"

RSpec.describe Decidim::SpidCie::Logoutrequest do
  subject(:name_id) { described_class.new.create_xml_document(settings).root.elements["saml:NameID"] }

  let(:settings) { OneLogin::RubySaml::Settings.new }

  context "con un identificativo e un formato configurato" do
    before do
      settings.name_identifier_value = "identificativo"
      settings.name_identifier_format = "urn:oasis:names:tc:SAML:2.0:nameid-format:transient"
    end

    it "usa il formato unspecified indipendentemente da quello configurato" do
      expect(name_id.text).to eq("identificativo")
      expect(name_id.attributes["Format"]).to eq("urn:oasis:names:tc:SAML:1.1:nameid-format:unspecified")
    end
  end

  context "senza identificativo" do
    it "genera un identificativo con formato transient" do
      expect(name_id.text).not_to be_empty
      expect(name_id.attributes["Format"]).to eq("urn:oasis:names:tc:SAML:2.0:nameid-format:transient")
    end
  end
end
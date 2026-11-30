# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::Spid::OmniauthCallbacksController do
  subject(:controller) { described_class.new }

  let(:tenant) { double(name: "spid") }

  before do
    allow(Decidim::Spid).to receive(:tenants).and_return([tenant])
    allow(controller).to receive(:session).and_return(session_data)
  end

  context "con il tenant presente nella sessione" do
    let(:session_data) { { "tenant-spid-name" => "spid" } }

    it "restituisce il tenant configurato" do
      expect(controller.send(:tenant)).to eq(tenant)
    end
  end

  context "senza il tenant nella sessione" do
    let(:session_data) { {} }

    it "solleva un errore anche se il percorso indica il provider" do
      allow(controller).to receive(:request).and_return(double(path: "/users/auth/spid/callback"))

      expect { controller.send(:tenant) }.to raise_error(RuntimeError, "Invalid SPID tenant")
    end

    it "solleva un errore anche se il provider è presente nei dati OAuth" do
      allow(controller).to receive(:oauth_hash).and_return(provider: "spid")

      expect { controller.send(:tenant) }.to raise_error(RuntimeError, "Invalid SPID tenant")
    end
  end
end
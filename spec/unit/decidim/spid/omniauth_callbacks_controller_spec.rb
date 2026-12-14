# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::Spid::OmniauthCallbacksController do
  describe "creazione della registrazione" do
    subject(:controller) { described_class.new }

    let(:registration_form) { double("form", provider: "spid", uid: "codice", email: "utente@example.org") }
    let(:form_builder) { double("form builder", from_params: registration_form) }
    let(:organization) { double("organizzazione", users: double("utenti")) }
    let(:dispatcher) { double("dispatcher") }

    before do
      allow(controller).to receive(:user_params_from_oauth_hash).and_return({ email: "utente@example.org" })
      allow(controller).to receive(:params).and_return(ActionController::Parameters.new)
      allow(controller).to receive(:session).and_return({})
      allow(controller).to receive(:invitation_token).and_return(nil)
      allow(controller).to receive(:verified_email).and_return("utente@example.org")
      allow(controller).to receive(:form).and_return(form_builder)
      allow(controller).to receive(:current_organization).and_return(organization)
      allow(Decidim::Identity).to receive(:find_by).and_return(nil)
      allow(controller).to receive(:set_flash_message)
      allow(controller).to receive(:render)
      allow(Decidim::Spid::CreateOmniauthSpidRegistration).to receive(:call) do |form, email, &block|
        expect(form).to eq(registration_form)
        expect(email).to eq("utente@example.org")
        dispatcher.instance_exec(&block)
      end
    end

    it "delega la validazione al comando e mostra il modulo quando non è valido" do
      allow(dispatcher).to receive(:on) { |event, &block| block.call if event == :invalid }
      allow(dispatcher).to receive(:set_flash_message)
      expect(dispatcher).to receive(:render).with(:new)
      expect(registration_form).not_to receive(:valid?)
      expect(registration_form).not_to receive(:invalid?)
      controller.create
    end

    context "quando l'utente è attivo" do
      let(:user) { double("utente", active_for_authentication?: true) }
      let(:identity) { double("identità") }

      before do
        allow(dispatcher).to receive(:on) { |event, &block| block.call(user) if event == :ok }
        allow(dispatcher).to receive(:sign_in_and_redirect)
        allow(dispatcher).to receive(:set_flash_message)
        allow(dispatcher).to receive(:session).and_return("tenant-spid-name" => "spid", "spid-uid" => "codice", "saml_transaction_id" => "transazione")
      end

      it "registra l'accesso senza versione per un'identità esistente" do
        allow(Decidim::Identity).to receive(:find_by).and_return(identity)
        expect(Decidim::ActionLogger).to receive(:log).with(:login, user, identity, nil, {
          resource: { title: I18n.t("decidim.admin_log.identity.providers.spid", default: "SPID") },
          timestamp_utc: match(/Z\z/), saml_transaction_id: "transazione"
        })

        controller.create
      end

      it "registra la nuova identità senza versione" do
        allow(controller).to receive(:session).and_return("tenant-spid-name" => "spid", "spid-uid" => "codice")
        allow(user).to receive(:identities).and_return(double("identità", find_by: identity))
        expect(Decidim::ActionLogger).to receive(:log).with(:registration, user, identity, nil, {
          resource: { title: I18n.t("decidim.admin_log.identity.providers.spid", default: "SPID") },
          timestamp_utc: match(/Z\z/), saml_transaction_id: "transazione"
        })

        controller.create
      end
    end
  end
end
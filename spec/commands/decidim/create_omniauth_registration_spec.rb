# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::CreateOmniauthRegistration, type: :command do
  let(:organization) { create(:organization, default_locale: :it, available_locales: [:it]) }
  let(:email) { "mario.rossi@example.org" }
  let(:provider) { "example" }
  let(:uid) { "123456" }
  let(:verified_email) { email }
  let(:params) do
    {
      email: email,
      name: "Mario Rossi",
      nickname: "mario_rossi",
      provider: provider,
      uid: uid,
      oauth_signature: Decidim::OmniauthRegistrationForm.create_signature(provider, uid),
      personal_name: "Mario",
      surname: "Rossi"
    }
  end
  let(:form) { Decidim::OmniauthRegistrationForm.from_params(params).with_context(current_organization: organization) }
  subject(:command) { described_class.new(form, verified_email) }

  it "crea un utente confermato con identità e campi aggiuntivi" do
    expect { command.call }.to change(Decidim::User, :count).by(1)
      .and change(Decidim::Identity, :count).by(1)

    user = organization.users.find_by!(email: email)
    expect(user).to be_confirmed
    expect(user.extended_data).to include("personal_name" => "Mario", "surname" => "Rossi")
    expect(user.identities).to exist(provider: provider, uid: uid)
  end

  it "rimuove i caratteri non ammessi dal nome" do
    params[:name] = "Mario <Rossi>"
    allow(form).to receive(:invalid?).and_return(false)

    expect { command.call }.to broadcast(:ok)
    expect(organization.users.find_by!(email: email).name).to eq("Mario Rossi")
  end

  it "richiama il callback di conferma per un nuovo utente verificato" do
    expect_any_instance_of(Decidim::User).to receive(:after_confirmation).and_call_original

    command.call

    expect(organization.users.find_by!(email: email)).to be_confirmed
  end

  context "con utente esistente non confermato" do
    let!(:user) { create(:user, organization: organization, email: email, confirmed_at: nil) }

    it "conferma l'utente richiamando il callback di conferma" do
      expect_any_instance_of(Decidim::User).to receive(:after_confirmation).and_call_original

      command.call

      expect(user.reload).to be_confirmed
    end
  end

  context "con avatar non raggiungibile" do
    it "crea l'utente anche se la connessione viene rifiutata" do
      params[:avatar_url] = "https://example.org/avatar.png"
      allow_any_instance_of(URI::HTTPS).to receive(:open).and_raise(Errno::ECONNREFUSED)

      expect { command.call }.to broadcast(:ok)
      expect(organization.users.find_by!(email: email).avatar).not_to be_attached
    end

    it "crea l'utente anche se il download restituisce un errore HTTP" do
      params[:avatar_url] = "https://example.org/avatar.png"
      allow_any_instance_of(URI::HTTPS).to receive(:open).and_raise(OpenURI::HTTPError.new("404", nil))

      expect { command.call }.to broadcast(:ok)
      expect(organization.users.find_by!(email: email).avatar).not_to be_attached
    end
  end

  context "senza email verificata" do
    let(:verified_email) { nil }

    it "crea un utente non confermato e accoda la conferma" do
      expect { command.call }.to have_enqueued_mail(Decidim::DecidimDeviseMailer, :confirmation_instructions)
      expect(organization.users.find_by!(email: email)).not_to be_confirmed
    end
  end

  context "con firma OAuth non valida" do
    before { params[:oauth_signature] = "non valida" }

    it "rifiuta la registrazione senza creare utenti" do
      expect { command.call }.to raise_error(Decidim::InvalidOauthSignature)
      expect(organization.users.find_by(email: email)).to be_nil
    end
  end
end
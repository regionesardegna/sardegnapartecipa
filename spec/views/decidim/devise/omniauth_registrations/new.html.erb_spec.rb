# frozen_string_literal: true

require "rails_helper"

# Mock del modulo mancante
module Decidim
  module FriendlySignup
    module NeedsHeaderSnippets; end
  end
end

RSpec.describe "decidim/devise/omniauth_registrations/new", type: :view do
  
  let(:organization) { build(:organization, host: "127.0.0.1", reference_prefix: "ORG") }

  before do
    view.extend Devise::Controllers::UrlHelpers
    
    # Estendiamo il modulo sia sul controller che direttamente sulla vista
    controller.class.include(Decidim::FriendlySignup::NeedsHeaderSnippets)
    view.extend(Decidim::FriendlySignup::NeedsHeaderSnippets)
    
    org = organization
    
    controller.define_singleton_method(:resource) { Decidim::User.new }
    controller.define_singleton_method(:resource_name) { :user }
    controller.define_singleton_method(:devise_mapping) { Devise.mappings[:user] }
    
    view.define_singleton_method(:resource) { Decidim::User.new }
    view.define_singleton_method(:resource_name) { :user }
    view.define_singleton_method(:devise_mapping) { Devise.mappings[:user] }
    view.define_singleton_method(:current_organization) { org }
    view.define_singleton_method(:omniauth_registrations_path) { |_resource_name = nil| "/users/omniauth_callbacks" }
    view.define_singleton_method(:form_required_explanation) { "I campi obbligatori sono contrassegnati" }
    view.define_singleton_method(:decidim_form_for) { |*args, &block| form_for(*args, &block) }
    
    allow(Decidim::FriendlySignup).to receive(:respond_to?).and_return(true)
  end

  context "quando l'utente si autentica con SPID" do
    before do
      session["decidim.omniauth_data"] = {
        "provider" => "spid",
        "info" => { "email" => "utente.spid@example.com" },
        "extra" => { "raw_info" => { "issuer" => "https://posteid.poste.it" } }
      }

      form = Decidim::OmniauthRegistrationForm.new(email: "utente.spid@example.com", raw_data: { "test" => "valore" })
      assign(:form, form)
    end

    it "rende il campo email valorizzato, readonly e col blur" do
      render

      expect(rendered).to include('value="utente.spid@example.com"')
      expect(rendered).to include('readonly="readonly"')
      expect(rendered).to include('this.blur();')
      # Verifichiamo la presenza del campo hidden cercando il suo attributo name
      expect(rendered).to include('name="user[raw_data]"')
    end

    it "verifica i campi email e raw_data risultanti dagli override" do
      render
      html = Nokogiri::HTML.fragment(rendered)
      email = html.css('input[name="user[email]"]')
      raw_data = html.css('input[type="hidden"][name="user[raw_data]"]')

      expect(email.size).to eq(1)
      expect(email.first["readonly"]).not_to be_nil
      expect(email.first["onfocus"]).to eq("this.blur();")
      expect(raw_data.size).to eq(1)
      expect(raw_data.first["value"]).to include("valore")
    end
  end

  context "quando l'utente si autentica con CIE" do
    before do
      session["decidim.omniauth_data"] = {
        "provider" => "spid",
        "info" => { "email" => "utente.cie@example.com" },
        "extra" => { "raw_info" => { "issuer" => "https://idserver.servizicid.interno.gov.it" } }
      }

      form = Decidim::OmniauthRegistrationForm.new(email: "utente.cie@example.com", raw_data: { "test" => "valore" })
      assign(:form, form)
    end

    it "rende il campo email liberamente modificabile" do
      render

      expect(rendered).to include('value="utente.cie@example.com"')
      expect(rendered).not_to include('readonly="readonly"')
      expect(rendered).not_to include('this.blur();')
    end

    it "verifica i campi email e raw_data risultanti dagli override" do
      render
      html = Nokogiri::HTML.fragment(rendered)
      email = html.css('input[name="user[email]"]')
      raw_data = html.css('input[type="hidden"][name="user[raw_data]"]')

      expect(email.size).to eq(1)
      expect(email.first["readonly"]).to be_nil
      expect(email.first["onfocus"]).to be_nil
      expect(raw_data.size).to eq(1)
      expect(raw_data.first["value"]).to include("valore")
    end
  end
  
  context "quando l'utente si autentica con SPID e la validazione fallisce (es. email già esistente)" do
    before do
      session["decidim.omniauth_data"] = {
        "provider" => "spid",
        "info" => { "email" => "esistente@example.com" },
        "extra" => { "raw_info" => { "issuer" => "https://posteid.poste.it" } }
      }

      form = Decidim::OmniauthRegistrationForm.new(email: "esistente@example.com")
      # Simuliamo l'errore di validazione del modello/database
      form.errors.add(:email, "è già presente nel sistema")
      assign(:form, form)
    end

    it "mantiene il campo readonly e col blur anche in caso di errore" do
      render

      expect(rendered).to include('value="esistente@example.com"')
      expect(rendered).to include('readonly="readonly"')
      expect(rendered).to include('this.blur();')
    end
  end

  context "quando l'utente si autentica con CIE e la validazione fallisce (es. email già esistente)" do
    before do
      session["decidim.omniauth_data"] = {
        "provider" => "spid",
        "info" => { "email" => "esistente@example.com" },
        "extra" => { "raw_info" => { "issuer" => "https://idserver.servizicid.interno.gov.it" } }
      }

      form = Decidim::OmniauthRegistrationForm.new(email: "esistente@example.com")
      # Simuliamo l'errore di validazione
      form.errors.add(:email, "è già presente nel sistema")
      assign(:form, form)
    end

    it "mantiene il campo modificabile anche in caso di errore di validazione" do
      render

      expect(rendered).to include('value="esistente@example.com"')
      expect(rendered).not_to include('readonly="readonly"')
      expect(rendered).not_to include('this.blur();')
    end
  end
  
end
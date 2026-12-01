# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::ExtraUserFields::UserExportSerializer do
  let(:organization) { create(:organization, default_locale: :it, available_locales: [:it]) }
  let(:resource) { create(:user, organization: organization, extended_data: extended_data) }
  let(:extended_data) do
    {
      gender: "other", country: "Italia", postal_code: "09100", date_of_birth: "2000-01-01",
      phone_number: "123456789", location: "Cagliari", underage: false,
      statutory_representative_email: "genitore@example.org", personal_name: "Maria", surname: "Rossi"
    }
  end

  describe "#serialize" do
    it "esporta tutti i campi aggiuntivi, inclusa la risposta negativa sulla minore età" do
      expect(described_class.new(resource).serialize).to include(extended_data)
    end

    context "quando i campi aggiuntivi non sono presenti" do
      let(:extended_data) { {} }

      it "esporta i campi mancanti con valore nullo" do
        expect(described_class.new(resource).serialize).to include(
          phone_number: nil, location: nil, underage: nil, statutory_representative_email: nil,
          personal_name: nil, surname: nil
        )
      end
    end
  end
end
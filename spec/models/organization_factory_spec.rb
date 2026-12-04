# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Factory dell'organizzazione" do
  it "usa le lingue predefinite del progetto" do
    organization = create(:organization)

    expect(organization.default_locale.to_s).to eq("it")
    expect(organization.available_locales.map(&:to_s)).to eq(["it"])
  end

  it "permette di specificare una lingua alternativa disponibile" do
    organization = create(:organization, default_locale: :en, available_locales: [:en])

    expect(organization.default_locale.to_s).to eq("en")
    expect(organization.available_locales.map(&:to_s)).to eq(["en"])
  end
end
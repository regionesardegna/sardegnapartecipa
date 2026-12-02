# frozen_string_literal: true

require "rails_helper"

RSpec.describe "decidim/extra_user_fields/_registration_form", type: :view do
  let(:organization) { build(:organization, available_locales: ["it"], default_locale: "it") }
  let(:fields) { [] }
  let(:form_object) do
    double(date_of_birth: nil, phone_number_extra_user_field_placeholder: {}, phone_number_extra_user_field_pattern: nil)
  end
  let(:form) { double(object: form_object) }

  before do
    org = organization
    view.define_singleton_method(:current_organization) { org }
    allow(organization).to receive(:extra_user_fields_enabled?).and_return(true)
    allow(organization).to receive(:activated_extra_field?) { |field| fields.include?(field) }
    allow(organization).to receive(:age_limit?).and_return(18)
    allow(view).to receive(:append_javascript_pack_tag)
    allow(view).to receive(:append_stylesheet_pack_tag)
    allow(view).to receive(:translated_attribute).and_return("Telefono")
    allow(form).to receive(:date_field).and_return("data")
    allow(form).to receive(:telephone_field).and_return("telefono")
    allow(form).to receive(:text_field).and_return("testo")
    allow(form).to receive(:check_box).and_return("minore")
  end

  def render_form
    render partial: "decidim/extra_user_fields/registration_form", locals: { f: form }
  end

  context "quando telefono e località sono attivi" do
    let(:fields) { [:phone_number, :location] }

    it "mostra entrambi i campi" do
      render_form
      expect(form).to have_received(:telephone_field).with(:phone_number, placeholder: "Telefono", pattern: nil)
      expect(form).to have_received(:text_field).with(:location)
    end
  end

  context "quando la minore età e la data di nascita sono attive" do
    let(:fields) { [:underage, :date_of_birth] }

    it "mostra i campi con gli identificativi richiesti dallo script" do
      render_form
      expect(form).to have_received(:date_field).with(:date_of_birth, id: "user_date_of_birth")
      expect(form).to have_received(:check_box).with(:underage, hash_including(id: "underage_checkbox"))
      expect(form).to have_received(:text_field).with(:statutory_representative_email)
      expect(rendered).to include('id="underage_fieldset"', 'id="statutory_representative_email_field"')
    end
  end

  context "quando è attiva solo la minore età" do
    let(:fields) { [:underage] }

    it "mostra il controllo e il campo del rappresentante" do
      render_form
      expect(form).to have_received(:check_box).with(:underage, hash_including(id: "underage_checkbox"))
      expect(form).to have_received(:text_field).with(:statutory_representative_email)
      expect(rendered).to include('id="statutory_representative_email_field"')
    end
  end

  context "quando i campi non sono attivi" do
    it "non mostra i campi aggiuntivi" do
      render_form
      expect(form).not_to have_received(:telephone_field)
      expect(form).not_to have_received(:check_box)
      expect(form).not_to have_received(:text_field)
    end
  end
end
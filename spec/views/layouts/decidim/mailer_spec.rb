# frozen_string_literal: true

require "rails_helper"

RSpec.describe "layouts/decidim/mailer", type: :view do
  let(:organization) do
    build(:organization, name: { "it" => "Sardegna", "en" => "Sardinia" }, available_locales: ["it", "en"], default_locale: "it")
  end

  before do
    assign(:organization, organization)
    allow(view).to receive(:stylesheet_pack_tag).and_return("")
    allow(view).to receive(:image_pack_tag).and_return("")
    allow(view).to receive(:render).and_call_original
    allow(view).to receive(:render).with(hash_including(partial: "layouts/decidim/mailer_logo")).and_return("")
  end

  [nil, "https://example.org/custom"].each do |custom_url|
    context(custom_url ? "con URL personalizzato" : "senza URL personalizzato") do
      it "mostra il nome tradotto dell'organizzazione" do
        assign(:custom_url_for_mail_root, custom_url)
        I18n.with_locale(:it) do
          render inline: "Contenuto", layout: "layouts/decidim/mailer"
        end
        expect(rendered).to include("Sardegna")
      end
    end
  end
end
# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::Exporters::FormPDF do
  let(:questionnaire) { double("questionario") }
  let(:answer) { double("risposta", questionnaire: questionnaire) }
  let(:serializer) { Decidim::Forms::UserAnswersSerializer }
  let(:organization) { double("organizzazione") }

  describe "inizializzazione e dati per il template" do
    it "accetta le risposte raggruppate del job amministrativo" do
      exporter = described_class.new([[answer]], serializer)

      expect(exporter.locals[:questionnaire]).to eq(questionnaire)
      expect(exporter.locals[:collection].size).to eq(1)
    end

    it "conserva l'organizzazione e le risposte raggruppate del mailer" do
      exporter = described_class.new(organization, [[answer]], serializer)

      expect(exporter.locals[:organization]).to eq(organization)
      expect(exporter.locals[:questionnaire]).to eq(questionnaire)
      expect(exporter.locals[:collection].size).to eq(1)
    end

    it "accetta anche risposte non raggruppate nel flusso personalizzato" do
      exporter = described_class.new(organization, [answer], serializer)

      expect(exporter.locals[:questionnaire]).to eq(questionnaire)
      expect(exporter.locals[:collection].size).to eq(1)
    end
  end
end
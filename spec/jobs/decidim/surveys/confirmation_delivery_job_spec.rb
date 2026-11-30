# frozen_string_literal: true

require "rails_helper"

describe Decidim::Surveys::ConfirmationDeliveryJob, type: :job do
  let(:user) { instance_double("Decidim::User") }
  let(:questionnaire) { instance_double("Decidim::Forms::Questionnaire") }
  let(:answers) { [instance_double("Decidim::Forms::Answer")] }
  let(:mail_delivery) { instance_double(ActionMailer::MessageDelivery, deliver_now: true) }

  before do
    allow(Decidim::Surveys::SurveyConfirmationMailer)
      .to receive(:confirmation)
      .with(user, questionnaire, answers)
      .and_return(mail_delivery)
  end

  context "quando il job viene eseguito" do
    it "invoca SurveyConfirmationMailer.confirmation una sola volta con deliver_now" do
      described_class.perform_now(user, questionnaire, answers)

      expect(Decidim::Surveys::SurveyConfirmationMailer)
        .to have_received(:confirmation)
        .with(user, questionnaire, answers)
        .once
      expect(mail_delivery).to have_received(:deliver_now).once
    end
  end
end

# frozen_string_literal: true

require "rails_helper"

describe Decidim::Forms::Concerns::HasQuestionnaire do
  let(:dummy_controller_class) do
    Class.new(Decidim::ApplicationController) do
      include Decidim::Forms::Concerns::HasQuestionnaire

      attr_accessor :current_user, :performed_flag, :response_double, :questionnaire_double, :session_token_value

      def performed?
        @performed_flag
      end

      def response
        @response_double
      end

      def questionnaire
        @questionnaire_double
      end

      def session_token
        @session_token_value
      end
    end
  end

  let(:controller_instance) { dummy_controller_class.new }
  let(:user) { instance_double("Decidim::User", id: 1) }
  let(:component) { instance_double("Decidim::Component", manifest_name: "surveys") }
  let(:survey) { instance_double("Decidim::Surveys::Survey", component: component) }
  let(:questionnaire) { instance_double("Decidim::Forms::Questionnaire", questionnaire_for: survey) }
  let(:response_double) { instance_double("ActionDispatch::Response", redirect?: true) }
  let(:user_answers) { [instance_double("Decidim::Forms::Answer")] }

  before do
    controller_instance.current_user = user
    controller_instance.performed_flag = true
    controller_instance.response_double = response_double
    controller_instance.questionnaire_double = questionnaire
    controller_instance.session_token_value = "token-123"

    allow(Decidim::Forms::Answer)
      .to receive(:where)
      .with(questionnaire: questionnaire, session_token: "token-123")
      .and_return(user_answers)
    allow(Decidim::Surveys::ConfirmationDeliveryJob).to receive(:perform_now)
  end

  describe "#answer" do
    it "passa al comando il modulo e il questionario secondo l'interfaccia 0.29" do
      questionnaire_form = double("modulo questionario")
      form_factory = double("fabbrica modulo")
      allow(controller_instance).to receive(:enforce_permission_to_answer_questionnaire)
      allow(controller_instance).to receive(:form).with(Decidim::Forms::QuestionnaireForm).and_return(form_factory)
      allow(controller_instance).to receive(:params).and_return({})
      allow(controller_instance).to receive(:ip_hash).and_return("ip")
      allow(form_factory).to receive(:from_params).and_return(questionnaire_form)
      expect(Decidim::Forms::AnswerQuestionnaire).to receive(:call).with(questionnaire_form, questionnaire)

      controller_instance.answer
    end
  end

  describe "#send_confirmation_email" do
    context "quando l'utente è autenticato e il salvataggio ha avuto successo (redirect)" do
      it "invoca ConfirmationDeliveryJob.perform_now una sola volta" do
        controller_instance.send(:send_confirmation_email)

        expect(Decidim::Surveys::ConfirmationDeliveryJob)
          .to have_received(:perform_now)
          .with(user, questionnaire, user_answers)
          .once
      end
    end

    context "quando la risposta non è un redirect (es. errore di validazione)" do
      let(:response_double) { instance_double("ActionDispatch::Response", redirect?: false) }

      it "non invoca ConfirmationDeliveryJob.perform_now" do
        controller_instance.send(:send_confirmation_email)

        expect(Decidim::Surveys::ConfirmationDeliveryJob).not_to have_received(:perform_now)
      end
    end

    context "quando l'azione non è stata eseguita" do
      before do
        controller_instance.performed_flag = false
      end

      it "non invoca ConfirmationDeliveryJob.perform_now" do
        controller_instance.send(:send_confirmation_email)

        expect(Decidim::Surveys::ConfirmationDeliveryJob).not_to have_received(:perform_now)
      end
    end

    context "quando current_user è assente (utente anonimo)" do
      before do
        controller_instance.current_user = nil
      end

      it "non invoca ConfirmationDeliveryJob.perform_now" do
        controller_instance.send(:send_confirmation_email)

        expect(Decidim::Surveys::ConfirmationDeliveryJob).not_to have_received(:perform_now)
      end
    end
  end
end

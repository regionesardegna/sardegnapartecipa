# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::Devise::SessionsController do
  let(:user) { instance_double(Decidim::User, admin?: false) }
  let(:controller_instance) { described_class.new }

  it "registra l'accesso senza associare una versione" do
    allow_any_instance_of(::Devise::SessionsController).to receive(:create).and_yield(user)
    expect(Decidim::ActionLogger).to receive(:log).with(:login, user, user, nil)

    controller_instance.create
  end

  it "registra l'uscita senza associare una versione" do
    action = described_class.instance_method(:destroy)
    allow(controller_instance).to receive(:current_user).and_return(user)
    allow(user).to receive(:invalidate_all_sessions!)
    allow(controller_instance).to receive(:params).and_return({})
    allow_any_instance_of(::Devise::SessionsController).to receive(:destroy)
    expect(Decidim::ActionLogger).to receive(:log).with(:logout, user, user, nil)

    action.bind_call(controller_instance)
  end
end

RSpec.describe Decidim::Devise::RegistrationsController do
  let(:controller_instance) { described_class.new }
  let(:user) { instance_double(Decidim::User, active_for_authentication?: true) }
  let(:dispatcher) { double("dispatcher") }
  let(:registration_form) { double("form") }

  it "registra l'utente attivo senza versione e con l'indirizzo IP" do
    allow(controller_instance).to receive(:params).and_return(user: {})
    allow(controller_instance).to receive(:current_locale).and_return(:it)
    allow(controller_instance).to receive(:form).and_return(double("form builder", from_params: registration_form))
    allow(Decidim::CreateRegistration).to receive(:call) { |_form, &block| dispatcher.instance_exec(&block) }
    allow(dispatcher).to receive(:on) { |event, &block| block.call(user) if event == :ok }
    allow(dispatcher).to receive(:request).and_return(double("request", remote_ip: "192.0.2.1"))
    allow(dispatcher).to receive(:set_flash_message!)
    allow(dispatcher).to receive(:sign_up)
    allow(dispatcher).to receive(:after_sign_up_path_for).and_return("/")
    allow(dispatcher).to receive(:respond_with)
    expect(Decidim::ActionLogger).to receive(:log).with(:registration, user, user, nil, { user: { ip: "192.0.2.1" } })

    controller_instance.create
  end
end
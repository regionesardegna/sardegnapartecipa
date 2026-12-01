# frozen_string_literal: true

require "rails_helper"
require "decidim/spid_cie/logoutresponse"

RSpec.describe Decidim::SpidCie::Logoutresponse do
  subject(:response) { described_class.allocate }

  before do
    allow(response).to receive(:options).and_return(matches_request_id: request_id)
    allow(response).to receive(:in_response_to).and_return("richiesta-originale")
    allow(response).to receive(:append_error).and_return(false)
  end

  context "con identificativo della richiesta corrispondente" do
    let(:request_id) { "richiesta-originale" }

    it "accetta la correlazione" do
      expect(response.send(:valid_in_response_to?)).to be(true)
    end
  end

  context "con identificativo della richiesta differente" do
    let(:request_id) { "altra-richiesta" }

    it "rifiuta la correlazione" do
      expect(response.send(:valid_in_response_to?)).to be(false)
    end
  end

  context "senza identificativo della richiesta in sessione" do
    let(:request_id) { nil }

    it "non verifica attualmente la correlazione" do
      expect(response.send(:valid_in_response_to?)).to be(true)
    end
  end
end
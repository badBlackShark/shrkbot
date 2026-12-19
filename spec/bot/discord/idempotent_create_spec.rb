# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Bot::Discord::IdempotentCreate do
  subject(:create) do
    described_class.call do
      attempts << outcomes.first
      outcomes.shift.then { |outcome| outcome.is_a?(Exception) ? raise(outcome) : outcome }
    end
  end

  let(:attempts) { [] }
  let(:created) { {id: "7"}.to_json }

  let(:edge_timeout) { wrapped(JSON::ParserError.new("unexpected character: '<!DOCTYPE'"), cause: RestClient::GatewayTimeout.new(nil, 504)) }

  before { allow(described_class).to receive(:sleep) }

  def wrapped(error, cause:)
    raise cause
  rescue
    begin
      raise error
    rescue => e
      e
    end
  end

  describe ".nonce" do
    it "fits Discord's 25-character limit" do
      expect(described_class.nonce.length).to be <= 25
    end

    it "is the same for the same key, so a retried job sends the nonce of its first run" do
      expect(described_class.nonce("job-1")).to eq(described_class.nonce("job-1"))
      expect(described_class.nonce("job-1")).not_to eq(described_class.nonce("job-2"))
    end
  end

  context "when Discord accepts the first attempt" do
    let(:outcomes) { [created] }

    it "returns the response" do
      expect(create).to eq(created)
    end
  end

  context "when Discord's edge times out once and discordrb fails to parse the HTML error page" do
    let(:outcomes) { [edge_timeout, created] }

    it "retries" do
      expect(create).to eq(created)
      expect(attempts.size).to eq(2)
    end

    it "waits before retrying" do
      create
      expect(described_class).to have_received(:sleep).with(described_class::BACKOFF_SECONDS)
    end
  end

  context "when the request times out on our side" do
    let(:read_timeout) { wrapped(RestClient::Exceptions::ReadTimeout.new, cause: Net::ReadTimeout.new) }
    let(:outcomes) { [wrapped(NoMethodError.new("undefined method 'body' for nil"), cause: read_timeout), created] }

    it "retries, because the message may or may not exist" do
      expect(create).to eq(created)
    end
  end

  context "when Discord answers 500 with a JSON body" do
    let(:outcomes) { [wrapped(Discordrb::Errors::UnknownError.new("500: Internal Server Error"), cause: RestClient::InternalServerError.new(nil, 500)), created] }

    it "retries" do
      expect(create).to eq(created)
    end
  end

  context "when Discord stays unavailable" do
    let(:outcomes) { Array.new(described_class::ATTEMPTS) { edge_timeout } }

    it "gives up after the last attempt and raises" do
      expect { create }.to raise_error(JSON::ParserError)
      expect(attempts.size).to eq(described_class::ATTEMPTS)
    end
  end

  context "when Discord refuses the request" do
    let(:outcomes) { [wrapped(Discordrb::Errors::NoPermission.new("Missing Access"), cause: RestClient::Forbidden.new(nil, 403)), created] }

    it "raises without retrying, since a retry gets the same answer" do
      expect { create }.to raise_error(Discordrb::Errors::NoPermission)
      expect(attempts.size).to eq(1)
    end
  end
end

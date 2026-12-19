# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Lfg::StartJob do
  subject(:perform) { described_class.perform_now(20, 500) }

  let(:joiner_ids) { [1, 2] }
  let(:start_ts) { 1.minute.ago.to_i }
  let!(:lfg_message) { create(:lfg_message, message_id: 500) }

  def message_json(joiner_ids:, start_ts:)
    rendered = Lfg::PostMessage.render(
      role_id: 55,
      creator_id: 99,
      start_ts:,
      message: nil,
      joiner_ids:,
      started: true
    )
    JSON.parse(rendered.to_json).to_json
  end

  before do
    allow(Bot::Config).to receive(:token).and_return("tok")
    allow(Discordrb::API::Channel).to receive(:message).and_return(message_json(joiner_ids:, start_ts:))
    allow(Bot::Discord::Components).to receive(:create_with_subject).and_return(700)
  end

  it "re-pings the joiners, mentioning them only" do
    expect(Bot::Discord::Components).to receive(:create_with_subject).with(
      hash_including(channel_id: 20, reply_to_id: 500, allowed_mentions: {parse: [], users: [1, 2]})
    ).and_return(700)
    perform
  end

  it "records the returned ping id on the message row" do
    expect(Ops::Lfg::Message::Update).to receive(:call).with(message: lfg_message, start_ping_id: 700)
    perform
  end

  it "mentions the joiners in the container so the pinged joiners are named" do
    expect(Bot::Discord::Components).to receive(:create_with_subject) do |**kwargs|
      content = kwargs[:rendered][:components].first[:components].first[:content]
      expect(content).to include("<@1>").and include("<@2>")
      700
    end
    perform
  end

  context "when nobody joined" do
    let(:joiner_ids) { [] }

    it "does not deliver a ping reply" do
      expect(Bot::Discord::Components).not_to receive(:create_with_subject)
      perform
    end

    it "does not update the message row" do
      expect(Ops::Lfg::Message::Update).not_to receive(:call)
      perform
    end
  end

  context "when the job runs well after the start, after an outage" do
    let(:start_ts) { (Lfg::StartJob::PING_GRACE + 1.minute).ago.to_i }

    it "does not ping, because the game is no longer starting now" do
      perform
      expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
    end
  end

  context "when no message row exists for the post" do
    before { lfg_message.destroy }

    it "still re-pings but records nothing" do
      expect(Bot::Discord::Components).to receive(:create_with_subject).and_return(700)
      expect(Ops::Lfg::Message::Update).not_to receive(:call)
      perform
    end
  end

  context "when recording the ping fails after it was sent" do
    before do
      allow(Ops::Lfg::Message::Update).to receive(:call).and_raise(ActiveRecord::ConnectionNotEstablished)
      allow(Rails.error).to receive(:report)
    end

    it "reports the failure instead of retrying, so the joiners are pinged once" do
      expect { perform }.not_to have_enqueued_job(described_class)
      expect(Bot::Discord::Components).to have_received(:create_with_subject).once
      expect(Rails.error).to have_received(:report).with(an_instance_of(ActiveRecord::ConnectionNotEstablished))
    end
  end

  context "when Discord fails the ping and the job retries" do
    subject(:perform) do
      ActiveJob::Base.execute(described_class.new(20, 500).serialize)
      ActiveJob::Base.execute(ActiveJob::Base.queue_adapter.enqueued_jobs.last)
    end

    let(:nonces) { [] }

    before do
      allow(Bot::Discord::Components).to receive(:create_with_subject) do |**kwargs|
        nonces << kwargs[:nonce]
        raise RestClient::GatewayTimeout.new(nil, 504) if nonces.one?

        700
      end
    end

    it "pings under the first run's nonce, so Discord drops the second ping if the first landed" do
      perform
      expect(nonces.size).to eq(2)
      expect(nonces.uniq.size).to eq(1)
    end
  end

  context "when the message is gone (404)" do
    before do
      allow(Discordrb::API::Channel).to receive(:message).and_raise(Discordrb::Errors::UnknownMessage.new("Unknown Message"))
    end

    it "no-ops without raising" do
      expect(Bot::Discord::Components).not_to receive(:create_with_subject)
      expect { perform }.not_to raise_error
    end
  end
end

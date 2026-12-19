# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Reminders::DeliverJob do
  subject(:perform) { described_class.perform_now(reminder_id) }

  let(:reminder) do
    create(:reminder, user_id: 10, channel_id: 20, server_id: 30, remind_at: 1.minute.ago, message: "hello")
  end
  let(:reminder_id) { reminder.id }

  before do
    allow(Bot::Config).to receive(:token).and_return("tok")
    allow(Discordrb::API::Channel).to receive(:create_message).and_return({id: 55}.to_json)
    allow(Discordrb::API::Channel).to receive(:edit_message)
  end

  context "in a channel" do
    it "posts the reminder as a content-first subject so the push notification has a preview, then deletes it" do
      expect(Discordrb::API::Channel).to receive(:create_message) do |token, channel_id, content, _tts, _embeds, _nonce, _attachments, allowed_mentions, _message_reference, components, flags|
        expect(token).to eq("Bot tok")
        expect(channel_id).to eq(20)
        expect(content).to eq("Reminder: hello <@10>")
        expect(allowed_mentions).to eq({parse: [], users: [10]})
        expect(components).to be_nil
        expect(flags).to be_nil
        {id: 55}.to_json
      end
      perform
      expect(Reminders::Reminder.exists?(reminder.id)).to be(false)
    end

    it "converts the message to a branded container" do
      expect(Discordrb::API::Channel).to receive(:edit_message) do |token, channel_id, message_id, content, _mentions, _embeds, components, flags|
        expect(token).to eq("Bot tok")
        expect(channel_id).to eq(20)
        expect(message_id).to eq(55)
        expect(content).to be_nil
        expect(flags).to eq(Bot::Discord::Components::COMPONENTS_V2)
        body = components.first[:components].first[:content]
        expect(body).to include("<@10>")
        expect(body).to include("hello")
      end
      perform
    end
  end

  context "when Discord is down" do
    before do
      allow(Discordrb::API::Channel).to receive(:create_message).and_raise(RestClient::ServiceUnavailable.new(nil, 503))
      allow(Bot::Discord::IdempotentCreate).to receive(:sleep)
    end

    it "retries later and keeps the reminder" do
      expect { perform }.to have_enqueued_job(described_class).with(reminder.id)
      expect(Reminders::Reminder.exists?(reminder.id)).to be(true)
    end
  end

  context "when Discord created the message but answered with errors until the job retried" do
    subject(:perform) do
      ActiveJob::Base.execute(described_class.new(reminder_id).serialize)
      ActiveJob::Base.execute(ActiveJob::Base.queue_adapter.enqueued_jobs.last)
    end

    let(:nonces) { [] }

    before do
      allow(Bot::Discord::IdempotentCreate).to receive(:sleep)
      allow(Discordrb::API::Channel).to receive(:create_message) do |*args|
        nonces << args[5]
        raise RestClient::GatewayTimeout.new(nil, 504) if nonces.size <= Bot::Discord::IdempotentCreate::ATTEMPTS

        {id: 55}.to_json
      end
    end

    it "sends the retry under the first run's nonce, so Discord returns the message instead of posting it twice" do
      perform
      expect(nonces.size).to eq(Bot::Discord::IdempotentCreate::ATTEMPTS + 1)
      expect(nonces.uniq.size).to eq(1)
      expect(Reminders::Reminder.exists?(reminder.id)).to be(false)
    end
  end

  context "when the reminder can no longer be delivered" do
    before do
      allow(Discordrb::API::Channel).to receive(:create_message).and_raise(Discordrb::Errors::NoPermission.new("Cannot send messages to this user"))
    end

    it "deletes the reminder without retrying" do
      expect { perform }.not_to have_enqueued_job(described_class)
      expect(Reminders::Reminder.exists?(reminder.id)).to be(false)
    end
  end

  context "when the user's account is gone" do
    before do
      reminder.update!(deliver_via_dm: true)
      allow(Discordrb::API::User).to receive(:create_pm).and_raise(Discordrb::Errors::UnknownUser.new("Unknown User"))
    end

    it "deletes the reminder without retrying" do
      expect { perform }.not_to have_enqueued_job(described_class)
      expect(Reminders::Reminder.exists?(reminder.id)).to be(false)
    end
  end

  context "when deleting the delivered reminder fails" do
    before do
      allow(Ops::Reminders::Delete).to receive(:call).and_raise(ActiveRecord::ConnectionNotEstablished)
      allow(Rails.error).to receive(:report)
    end

    it "reports the failure instead of retrying, so the reminder is posted once" do
      expect { perform }.not_to have_enqueued_job(described_class)
      expect(Discordrb::API::Channel).to have_received(:create_message).once
      expect(Rails.error).to have_received(:report).with(an_instance_of(ActiveRecord::ConnectionNotEstablished))
    end
  end

  context "when the user deletes the reminder while it cannot be delivered" do
    before do
      allow(Discordrb::API::Channel).to receive(:create_message) do
        Reminders::Reminder.find(reminder.id).destroy!
        raise Discordrb::Errors::NoPermission, "Cannot send messages to this user"
      end
    end

    it "discards without raising" do
      expect { perform }.not_to raise_error
    end
  end

  context "when the reminder is already gone" do
    let(:reminder_id) { "rmd_missing" }

    it "no-ops (idempotent)" do
      expect(Discordrb::API::Channel).not_to receive(:create_message)
      expect { perform }.not_to raise_error
    end
  end

  context "when the reminder has no server (DM-origin) and no DM flag" do
    let(:reminder) do
      create(:reminder, user_id: 10, channel_id: 20, server_id: nil, remind_at: 1.minute.ago, message: "hello")
    end

    it "delivers to the original channel" do
      expect(Discordrb::API::Channel).to receive(:create_message).with("Bot tok", 20, any_args).and_return({id: 55}.to_json)
      perform
    end
  end

  context "when the user requested DM delivery" do
    before do
      reminder.update!(deliver_via_dm: true)
      allow(Discordrb::API::User).to receive(:create_pm).with("Bot tok", 10).and_return({id: 77}.to_json)
    end

    it "delivers via DM" do
      expect(Discordrb::API::Channel).to receive(:create_message).with("Bot tok", 77, any_args).and_return({id: 55}.to_json)
      perform
    end
  end

  context "when the server forces DM delivery" do
    before do
      create(:server_configuration, discord_id: 30, force_dm_reminders: true)
      allow(Discordrb::API::User).to receive(:create_pm).with("Bot tok", 10).and_return({id: 88}.to_json)
    end

    it "delivers via DM" do
      expect(Discordrb::API::Channel).to receive(:create_message).with("Bot tok", 88, any_args).and_return({id: 55}.to_json)
      perform
    end
  end
end

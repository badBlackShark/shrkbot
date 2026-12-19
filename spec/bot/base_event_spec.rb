# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Bot::BaseEvent do
  let(:event) { double("event", bot: double("bot")) }

  def event_class(&body)
    Class.new(described_class) { define_method(:handle, &body) }
  end

  context "when #handle succeeds" do
    subject(:call) { klass.new(event).call }

    let(:handled) { double("handle spy") }
    let(:klass) do
      spy = handled
      event_class { spy.run }
    end

    it "runs #handle" do
      expect(handled).to receive(:run)
      call
    end
  end

  context "when #handle raises" do
    subject(:call) { klass.new(event).call }

    let(:klass) { event_class { raise "boom" } }

    before { allow(Bot::ErrorReporter).to receive(:report) }

    it "reports the error and returns nil" do
      expect(call).to be_nil
      expect(Bot::ErrorReporter).to have_received(:report).with(hash_including(error: an_instance_of(RuntimeError), guild_id: nil))
    end

    context "on an interaction, which carries the guild as an ID" do
      let(:event) { double("event", bot: double("bot"), server_id: 555) }

      it "reports the guild it hit" do
        call
        expect(Bot::ErrorReporter).to have_received(:report).with(hash_including(guild_id: 555))
      end
    end

    context "on a gateway event that carries the server" do
      let(:event) { double("event", bot: double("bot"), server: double("server", resolve_id: 777)) }

      it "reports the guild it hit" do
        call
        expect(Bot::ErrorReporter).to have_received(:report).with(hash_including(guild_id: 777))
      end
    end

    context "on a message sent in a DM, whose server is nil" do
      let(:event) { double("event", bot: double("bot"), server: nil) }

      it "reports without a guild" do
        call
        expect(Bot::ErrorReporter).to have_received(:report).with(hash_including(guild_id: nil))
      end
    end
  end

  describe ".dispatch" do
    let(:handled) { double("handle spy") }
    let(:klass) do
      spy = handled
      event_class { spy.run }
    end

    it "instantiates the event class and runs #handle" do
      expect(handled).to receive(:run)
      klass.dispatch(event)
    end
  end

  describe "#handle" do
    subject(:klass) { Class.new(described_class) }

    it "is abstract" do
      expect { klass.new(event).handle }.to raise_error(AbstractMethodError)
    end
  end

  describe ".event_attributes" do
    context "without an `on` declaration" do
      let(:klass) { Class.new(described_class) }

      it "defaults to empty" do
        expect(klass.event_attributes).to eq({})
      end
    end

    context "with attributes on the `on` declaration" do
      let(:klass) { Class.new(described_class) { on :button, custom_id: /x/ } }

      it "captures them alongside the events" do
        expect(klass.discord_events).to eq([:button])
        expect(klass.event_attributes).to eq(custom_id: /x/)
      end
    end
  end

  describe "the registrable event classes" do
    subject(:unknown_events) { declared_events - Discordrb::EventContainer.instance_methods }

    let(:declared_events) do
      Rails.application.eager_load!
      described_class.descendants.select(&:registrable).flat_map(&:discord_events).uniq
    end

    it "only declare handlers discordrb defines" do
      expect(unknown_events).to be_empty
    end
  end
end

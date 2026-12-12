# frozen_string_literal: true

require "rails_helper"

RSpec.describe Feeds::TwitchCategory::StreamSample do
  subject(:sample) { described_class.call("7", server_configuration:) }

  let(:server_configuration) { create(:server_configuration) }
  let(:category_streams) { instance_double(Integrations::Twitch::CategoryStreams) }
  let(:stream) do
    Integrations::Twitch::Stream.new(
      id: "s1",
      user_id: "1",
      user_login: "LiveOne",
      user_name: "Live One",
      category_id: "7",
      category_name: "Chess",
      title: "Ranked",
      viewer_count: 12,
      started_at: Time.zone.parse("2026-11-01 09:00:00"),
      language: "de"
    )
  end

  before do
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    allow(Integrations::Twitch::CategoryStreams).to receive(:new).and_return(category_streams)
    allow(category_streams).to receive(:current).with("7").and_return([stream])
  end

  it "reduces each stream to viewers, language and a lowercase login" do
    expect(sample).to eq([{viewers: 12, language: "de", login: "liveone", followed: false}])
  end

  context "when the server follows the channel directly for Live" do
    let(:direct_server) { server_configuration }
    let(:direct_categories) { [] }
    let(:direct_type) { "Integrations::Twitch::StreamStarted" }

    before do
      watch = create(:integration_watch, :twitch, external_id: "1")
      direct = create(:feed_subscription, :twitch, :active, server_configuration: direct_server, watch:)
      direct.settings.update!(categories: direct_categories)
      create(:feed_subscribed_event, subscription: direct, event_type: direct_type)
    end

    it "flags the stream, since that follow posts it instead" do
      expect(sample.first).to include(followed: true)
    end

    context "when its category filter leaves this category out" do
      let(:direct_categories) { [{"id" => "8", "name" => "Elsewhere"}] }

      it "does not flag it" do
        expect(sample.first).to include(followed: false)
      end
    end

    context "when it follows clips only" do
      let(:direct_type) { "Integrations::Twitch::ClipCreated" }

      it "does not flag it" do
        expect(sample.first).to include(followed: false)
      end
    end

    context "when another server follows it" do
      let(:direct_server) { create(:server_configuration) }

      it "does not flag it" do
        expect(sample.first).to include(followed: false)
      end
    end
  end

  context "when Twitch fails" do
    before do
      allow(category_streams).to receive(:current).and_raise(Integrations::Unavailable, "api.twitch.tv responded 503")
      allow(Rails.logger).to receive(:warn)
    end

    it "is nil and logs the failure" do
      expect(sample).to be_nil
      expect(Rails.logger).to have_received(:warn).with(/streams for Twitch category 7/)
    end

    context "when the page is loaded again within the minute" do
      before do
        described_class.call("7", server_configuration:)
      end

      it "does not ask Twitch again" do
        sample

        expect(category_streams).to have_received(:current).once
      end
    end
  end
end

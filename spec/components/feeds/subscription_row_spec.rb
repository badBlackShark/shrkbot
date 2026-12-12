# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::Feeds::SubscriptionRow do
  include_context "component view context"

  subject(:document) do
    html = described_class.new(subscription:, source:, labels: Feeds::RouteLabels.new(subscription.server_configuration)).render_in(view_context)
    Nokogiri::HTML5.fragment(html)
  end

  let(:source) { ::Feeds::Twitch }
  let(:roles) { {1 => "Streams"} }
  let(:channels) { {555_000 => "clips"} }
  let(:failing_since) { 25.hours.ago }
  let(:watch) { create(:integration_watch, :twitch, failing_since:) }
  let(:subscription) { create(:feed_subscription, :twitch, watch:) }
  let(:server) { subscription.server_configuration }
  let(:text) { document.text.squish }
  let(:badges) { document.css("span").map { |badge| badge.text.squish } }

  before do
    channels.each { |discord_id, name| create(:server_channel, server_configuration: server, discord_id:, name:) }
    roles.each { |discord_id, name| create(:server_role, server_configuration: server, discord_id:, name:) }
  end

  it "says Twitch has not answered for the channel's videos and clips, and that live posts still work" do
    expect(text).to include(
      "Twitch hasn't answered for this channel's videos and clips since",
      "UTC; live posts still work."
    )
  end

  context "with a followed category" do
    let(:source) { ::Feeds::TwitchCategory }
    let(:watch) { create(:integration_watch, :twitch_category, failing_since:) }
    let(:subscription) { create(:feed_subscription, :twitch_category, watch:) }

    before do
      subscription.settings.update!(role_id: 1)
      subscription.follow("Integrations::Twitch::StreamStarted")
      subscription.save!
    end

    it "says Twitch has not answered for the category" do
      expect(text).to include("Twitch hasn't answered for this category since", "resumes posting once Twitch answers.")
    end

    it "shows the follow's role and no post-type badge, since a category follow has one type" do
      expect(text).to include("pings @Streams")
      expect(badges).not_to include(a_string_starting_with("Going live"))
    end
  end

  context "when a followed type posts to a channel of its own" do
    let(:channels) { {555_000 => "clips", 556 => "vods"} }
    let(:roles) { {1 => "Streams", 2 => "Clips"} }

    before do
      subscription.settings.update!(clips_role_id: 2, live_role_id: 1)
      subscription.follow("Integrations::Twitch::ClipCreated", channel_id: 556)
      subscription.follow("Integrations::Twitch::StreamStarted")
      subscription.save!
    end

    it "adds the channel to that badge only" do
      expect(badges).to include("All clips · #vods · @Clips", "Going live · @Streams")
    end

    context "when a type's channel is the follow's own" do
      before do
        subscription.follow("Integrations::Twitch::HighlightPublished", channel_id: subscription.channel_id)
        subscription.save!
      end

      it "shows the plain label" do
        expect(badges).to include("New highlight")
      end
    end

    context "when that channel was deleted" do
      let(:channels) { {555_000 => "clips"} }

      it "says so on the badge" do
        expect(badges).to include("All clips · channel deleted · @Clips")
      end
    end
  end

  context "when every followed type pings the same role" do
    let(:source) { ::Feeds::Steam }
    let(:roles) { {7 => "Updates"} }
    let(:watch) { create(:integration_watch) }
    let(:subscription) do
      build(:steam_feed_subscription, role_id: 7, watch:).tap do |built|
        built.follow("Integrations::Steam::PatchNotesPublished")
        built.follow("Integrations::Steam::AnnouncementPublished")
        built.save!
      end
    end

    it "shows the role in the meta line" do
      expect(text).to include("#clips - pings @Updates")
    end

    it "leaves the badges plain" do
      expect(text).to include("Patch notes").and include("Announcements")
      expect(text).not_to include("Patch notes · @")
    end
  end

  context "when followed types ping different roles" do
    let(:roles) { {1 => "Streams", 2 => "Clips"} }

    before do
      subscription.settings.update!(live_role_id: 1, highlights_role_id: 2)
      subscription.follow("Integrations::Twitch::StreamStarted")
      subscription.follow("Integrations::Twitch::HighlightPublished")
      subscription.save!
    end

    it "names each role on its badge" do
      expect(text).to include("Going live · @Streams").and include("New highlight · @Clips")
    end

    it "drops the shared ping from the meta line" do
      expect(text).not_to include("pings")
    end

    context "when one of them pings no role" do
      let(:roles) { {1 => "Streams"} }

      before do
        subscription.settings.update!(highlights_role_id: nil)
      end

      it "leaves that badge plain" do
        expect(badges).to include("Going live · @Streams", "New highlight")
      end
    end

    context "when one of the roles was deleted" do
      let(:roles) { {1 => "Streams"} }

      it "says so on that badge" do
        expect(badges).to include("New highlight · a role that was deleted")
      end
    end
  end
end

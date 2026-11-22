# frozen_string_literal: true

require "rails_helper"

RSpec.describe Feeds::TwitchCategory::Settings do
  subject(:settings) { subscription.settings }

  let(:subscription) { create(:feed_subscription, :twitch_category) }

  it "starts with no floor and no filters" do
    expect(settings).to have_attributes(min_viewers: 0, languages: [], excluded_channels: [], show_viewers: true, show_preview_frame: true)
  end

  describe "validations" do
    {
      "a negative floor" => {min_viewers: -1},
      "a fractional floor" => {min_viewers: 1.5},
      "an unknown live end mode" => {live_end_mode: "vanish"},
      "an unknown switched-away mode" => {switched_away: "vanish"},
      "text that is not a language code" => {languages: ["English"]},
      "a well-formed code outside the list" => {languages: ["xx"]},
      "more languages than the cap" => {languages: Array.new(described_class::MAX_LANGUAGES + 1, "en")},
      "more excluded channels than the cap" => {excluded_channels: Array.new(described_class::MAX_EXCLUDED + 1) { |index| "channel_#{index}" }},
      "an excluded name that is not a Twitch login" => {excluded_channels: ["not a login!"]}
    }.each do |name, attributes|
      context "with #{name}" do
        before do
          settings.assign_attributes(attributes)
        end

        it { is_expected.not_to be_valid }
      end
    end

    context "with every language the picker offers" do
      before do
        settings.languages = Feeds::TwitchCategory::LANGUAGES
      end

      it { is_expected.to be_valid }
    end

    context "with a language code, a regional code and other" do
      before do
        settings.languages = %w[en zh-hk other]
      end

      it { is_expected.to be_valid }
    end
  end

  describe "#excluded_channels=" do
    before do
      settings.excluded_channels = ["@Name", "https://twitch.tv/Name/", " other ", ""]
    end

    it "reduces handles and links to lowercase logins, once each" do
      expect(settings.excluded_channels).to eq(%w[name other])
    end
  end

  describe "#accepts_stream?" do
    subject(:accepted) { settings.accepts_stream?(event) }

    let(:event) { build(:twitch_stream_started_event, login: "Streamer", language: "de") }

    it { is_expected.to be(true) }

    context "with a language filter that includes the stream's" do
      before do
        settings.languages = %w[en de]
      end

      it { is_expected.to be(true) }
    end

    context "with a language filter that leaves it out" do
      before do
        settings.languages = %w[en]
      end

      it { is_expected.to be(false) }
    end

    context "with a language filter and a stream of unknown language" do
      let(:event) { build(:twitch_stream_started_event, login: "streamer", language: nil) }

      before do
        settings.languages = %w[en]
      end

      it { is_expected.to be(false) }
    end

    context "when the streamer is excluded" do
      before do
        settings.excluded_channels = ["@streamer"]
      end

      it { is_expected.to be(false) }
    end
  end

  describe "#meets_floor?" do
    subject(:met) { settings.meets_floor?(event) }

    let(:event) { build(:twitch_stream_sampled_event, viewer_count:) }
    let(:viewer_count) { 50 }

    before do
      settings.min_viewers = 50
    end

    it { is_expected.to be(true) }

    context "when one viewer short" do
      let(:viewer_count) { 49 }

      it { is_expected.to be(false) }
    end

    context "when the event carries no count" do
      let(:viewer_count) { nil }

      it { is_expected.to be(false) }
    end
  end

  describe "#show_image?" do
    subject(:shown) { settings.show_image?("Integrations::Twitch::StreamStarted") }

    before do
      settings.show_preview_frame = false
    end

    it "follows the preview frame toggle" do
      expect(shown).to be(false)
    end
  end
end

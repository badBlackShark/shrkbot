# frozen_string_literal: true

require "rails_helper"

RSpec.describe Feeds::TwitchCategory::PreviewSamples do
  subject(:samples) { described_class.new(watch_name: "Factorio", event_type: "Integrations::Twitch::StreamStarted") }

  it "shows a sample streamer as the channel and the followed category as the game" do
    expect(samples.tokens(%w[streamer category title])).to eq(
      "streamer" => "SomeStreamer",
      "category" => "Factorio",
      "title" => "First run of the day"
    )
  end

  it "puts the followed category on the card" do
    expect(samples.card).to include(
      eyebrow: start_with("SomeStreamer"),
      title: "First run of the day",
      body: include(include(text: "Streaming Factorio"))
    )
  end
end

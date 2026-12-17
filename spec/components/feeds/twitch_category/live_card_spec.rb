# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::Feeds::TwitchCategory::LiveCard do
  include_context "component view context"

  subject(:document) { Nokogiri::HTML.fragment(described_class.new(subscription:).render_in(view_context)) }

  let(:subscription) { build(:feed_subscription, :twitch_category) }
  let(:live) { "Integrations::Twitch::StreamStarted" }

  it "always subscribes to Live, with no switch to turn it off" do
    expect(document.css("input[name^='subscription[event_types]']").map { |input| input.attributes.slice("type", "name", "value").transform_values(&:value) })
      .to eq([{"type" => "hidden", "name" => "subscription[event_types][#{live}]", "value" => "1"}])
  end

  it "states the top-100 limit before the first setting" do
    expect(document.text.index("shrkbot can only see the top 100 streams per category.")).to be < document.text.index("Show the viewer count")
  end

  it "warns that streams live at the moment of following won't be posted" do
    expect(document.text).to include("Streams that are currently live when you follow won't be posted.")
  end

  context "when the follow is saved" do
    before { subscription.save! }

    it "drops that warning, since the moment has passed" do
      expect(document.text).not_to include("currently live")
    end
  end
end

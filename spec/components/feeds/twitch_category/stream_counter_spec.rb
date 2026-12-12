# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::Feeds::TwitchCategory::StreamCounter do
  include_context "component view context"

  subject(:counter) { Nokogiri::HTML.fragment(described_class.new(server_configuration:, category_id: "7", category_name: "The Bazaar").render_in(view_context)).at_css("p") }

  let(:server_configuration) { build(:server_configuration, discord_id: 42) }

  it "is a status region that starts on a placeholder" do
    expect(counter["role"]).to eq("status")
    expect(counter.text).to eq("Counting streams…")
  end

  it "points the controller at the category's stream endpoint" do
    expect(counter["data-controller"]).to eq("category-counter")
    expect(counter["data-category-counter-url-value"]).to eq("/servers/42/twitch/categories/7/streams")
  end

  it "hands the controller every sentence, naming the category, with slots for the count and the total" do
    expect(counter["data-category-counter-matched-value"]).to eq("Live streams in The Bazaar that match these filters right now: {count} of {total}")
    expect(counter["data-category-counter-none-value"]).to eq("No streams in The Bazaar are live right now.")
    expect(counter["data-category-counter-failed-value"]).to eq("Couldn't reach Twitch to count streams. Reload the page to try again.")
  end
end

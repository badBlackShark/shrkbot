# frozen_string_literal: true

require "rails_helper"

RSpec.describe Feeds::Twitch::CategorySearch do
  subject(:results) { described_class.call(query) }

  let(:query) { " Mine " }
  let(:categories) { instance_double(Integrations::Twitch::Categories) }
  let(:games) { [Integrations::Twitch::Game.new(id: "27471", name: "Minecraft", box_art_url: "https://example.test/box.jpg")] }

  before do
    allow(Integrations::Twitch::Categories).to receive(:new).and_return(categories)
    allow(categories).to receive(:search).and_return(games)
  end

  it "returns plain id and name hashes from the trimmed query" do
    expect(results).to eq([{"id" => "27471", "name" => "Minecraft"}])
    expect(categories).to have_received(:search).with("Mine")
  end

  context "when Twitch ranks loose matches above the category typed" do
    let(:query) { "the bazaar" }
    let(:games) do
      ["Bazaar Tycoon", "The Elder Scrolls Online", "Grand Bazaar Rush", "The Bazaar", "TheBazaarGame"].each_with_index.map do |name, index|
        Integrations::Twitch::Game.new(id: index.to_s, name:, box_art_url: "https://example.test/box.jpg")
      end
    end

    it "puts the exact name first, then names that start with it, then the rest in Twitch's order" do
      expect(results.pluck("name")).to eq(["The Bazaar", "TheBazaarGame", "Bazaar Tycoon", "The Elder Scrolls Online", "Grand Bazaar Rush"])
    end

    context "when the query is one word of the name" do
      let(:query) { "bazaar" }

      it "puts the name without its leading article first, then prefixes, then names with a word starting with it" do
        expect(results.pluck("name")).to eq(["The Bazaar", "Bazaar Tycoon", "Grand Bazaar Rush", "The Elder Scrolls Online", "TheBazaarGame"])
      end
    end
  end

  context "when the category typed is far down Twitch's list" do
    let(:query) { "Dwarf  For" }
    let(:games) do
      loose = Array.new(30) { |index| Integrations::Twitch::Game.new(id: index.to_s, name: "Dwarf Thing #{index}", box_art_url: "https://example.test/box.jpg") }
      loose + [Integrations::Twitch::Game.new(id: "99", name: "Dwarf Fortress", box_art_url: "https://example.test/box.jpg")]
    end

    it "searches with single spaces and shows the 20 closest, the typed category first" do
      expect(results.size).to eq(20)
      expect(results.first["name"]).to eq("Dwarf Fortress")
      expect(categories).to have_received(:search).with("Dwarf For")
    end
  end

  context "with a query longer than the bound" do
    let(:query) { "a" * 150 }

    it "sends only the first 100 characters" do
      results

      expect(categories).to have_received(:search).with("a" * 100)
    end
  end

  context "with a blank query" do
    let(:query) { "  " }

    it "is empty and does not call Twitch" do
      expect(results).to eq([])
      expect(Integrations::Twitch::Categories).not_to have_received(:new)
    end
  end

  context "when Twitch fails" do
    before { allow(categories).to receive(:search).and_raise(Integrations::Unavailable) }

    it { is_expected.to be_nil }

    it "caches nothing, so the next call asks Twitch again" do
      allow(Rails.cache).to receive(:write)

      results
      described_class.call(query)

      expect(Rails.cache).not_to have_received(:write)
      expect(categories).to have_received(:search).twice
    end
  end
end

# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::PluginIdentity do
  include_context "component view context"

  subject(:html) do
    described_class.new(key: :twitch, enabled:).render_in(view_context) { "<i>extra</i>".html_safe }
  end

  let(:enabled) { true }
  let(:title_line) { Nokogiri::HTML5.fragment(html).at_css("div.flex-wrap") }

  before do
    allow(PluginCatalog).to receive(:recently_added?).and_return(false)
  end

  it "shows the plugin's name and catalog description" do
    expect(html).to include("Twitch").and include(CGI.escapeHTML(PluginCatalog.description(:twitch)))
  end

  it "puts the caller's badges between the name and the catalog badges" do
    expect(title_line.children.map { |node| node.text.strip }).to match(["Twitch", "extra", start_with(I18n.t("components.plugin_badges.beta"))])
  end

  context "when the plugin is disabled" do
    let(:enabled) { false }

    it "renders the muted tile" do
      expect(html).to include("bg-surface-sunken text-text-muted")
    end
  end
end

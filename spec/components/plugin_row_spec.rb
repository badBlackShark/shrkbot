# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::PluginRow do
  include_context "component view context"

  subject(:html) do
    described_class.new(server_configuration:, row:).render_in(view_context)
  end

  let(:server_configuration) { create(:server_configuration, discord_id: 900_000_001) }
  let(:row) { PluginStatus::Row.new(key: :roles, enabled: true, configured: true, manageable:, toggleable:, bespoke:) }
  let(:manageable) { true }
  let(:toggleable) { true }
  let(:bespoke) { false }

  it "shows the catalog description" do
    expect(html).to include(CGI.escapeHTML(PluginCatalog.description(:roles)))
  end

  context "when the plugin was added recently" do
    before do
      allow(PluginCatalog).to receive_messages(recently_added?: true, beta?: false)
    end

    it "shows the New badge" do
      expect(html).to include("New</span>")
    end
  end

  context "when the user may configure the plugin" do
    it "links to the configuration page" do
      expect(html).to include(%(href="/servers/900000001/roles"))
    end

    it "leaves the toggle interactive" do
      expect(html).not_to include("disabled")
    end
  end

  context "for a group row" do
    let(:row) { PluginStatus::Row.new(key: :moderation, enabled: true, configured: true, toggleable: false, members: PluginStatus::Members.new(enabled: 1, total: 2)) }

    it "shows how many members are enabled" do
      expect(html).to include("1 of 2 enabled")
    end

    it "renders no toggle and no status badge" do
      expect(html).not_to include("checkbox")
      expect(html).not_to include("Enabled")
    end

    it "links to the group page" do
      expect(html).to include(%(href="/servers/900000001/moderation"))
    end

    it "keeps the toggle's slot so Configure lines up with the other rows" do
      expect(html).to include(%(<span class="w-11 flex-none" aria-hidden="true"></span>))
    end
  end

  context "for a group row with every member disabled" do
    let(:row) { PluginStatus::Row.new(key: :moderation, enabled: false, configured: true, toggleable: false, members: PluginStatus::Members.new(enabled: 0, total: 2)) }

    it "shows none of the members enabled" do
      expect(html).to include("0 of 2 enabled")
    end
  end

  context "for a plugin row" do
    it "shows no member count" do
      expect(html).not_to match(/\d of \d enabled/)
    end
  end

  context "when the user may not configure the plugin" do
    let(:manageable) { false }

    it "drops the link to the configuration page" do
      expect(html).not_to include(%(href="/servers/900000001/roles"))
    end

    it "disables the toggle and says why" do
      expect(html).to include("disabled")
      expect(html).to include(CGI.escapeHTML(I18n.t("components.plugin_row.not_manageable")))
    end

    it "disables the configure button and says why too" do
      expect(html).not_to include(%(href="/servers/900000001/roles"))
      expect(html).to include(CGI.escapeHTML(I18n.t("components.plugin_row.not_manageable")))
    end
  end

  context "when the user may configure the plugin but not toggle it" do
    let(:toggleable) { false }

    it "disables the toggle and says an admin must do it" do
      expect(html).to include("disabled")
      expect(html).to include(CGI.escapeHTML(I18n.t("components.plugin_row.admin_only")))
    end
  end

  context "when the server configuration is a preview" do
    let(:server_configuration) { create(:server_configuration, :preview) }

    it "disables the toggle instead of letting it submit" do
      expect(html).to include("disabled")
    end

    it "says why in the tooltip" do
      expect(html).to include(CGI.escapeHTML(I18n.t("components.plugin_row.preview_locked")))
    end
  end

  context "when the plugin is bespoke" do
    let(:bespoke) { true }

    it "marks it with a badge" do
      expect(html).to include(I18n.t("components.bespoke_badge.label"))
    end
  end

  it "leaves the badge off a plugin every server can have" do
    expect(html).not_to include(I18n.t("components.bespoke_badge.label"))
  end
end

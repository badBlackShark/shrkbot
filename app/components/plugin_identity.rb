# frozen_string_literal: true

class Components::PluginIdentity < Components::Base
  include Components::PluginNav

  def initialize(key:, enabled: true)
    @key = key
    @enabled = enabled
  end

  def view_template
    render Components::PluginTile.new(icon: plugin_icon(@key), enabled: @enabled)
    div(class: "min-w-0 flex-1") do
      div(class: "flex flex-wrap items-center gap-2") do
        span(class: "font-display font-semibold") { t("components.plugin_row.plugin.#{@key}.name") }
        yield if block_given?
        render Components::PluginBadges.new(key: @key)
      end
      p(class: "mt-0.5 text-sm leading-[1.5] text-pretty text-text-secondary") { PluginCatalog.description(@key) }
    end
  end
end

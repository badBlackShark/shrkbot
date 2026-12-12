# frozen_string_literal: true

class Components::Feeds::TwitchCategory::StreamCounter < Components::Base
  def initialize(server_configuration:, category_id:, category_name:)
    @config = server_configuration
    @category_id = category_id
    @category_name = category_name
  end

  def view_template
    p(class: "font-medium", role: "status", data:) do
      t(".counting")
    end
  end

  private

  def data
    {
      controller: "category-counter",
      category_counter_url_value: server_twitch_category_streams_path(@config.discord_id, @category_id),
      category_counter_none_value: t(".none", category: @category_name),
      category_counter_matched_value: t(".matched", category: @category_name, count: "{count}", total: "{total}"),
      category_counter_failed_value: t(".failed")
    }
  end
end

# frozen_string_literal: true

class Components::Feeds::TwitchCategory::LiveCard < Components::Base
  EVENT_TYPE = ::Integrations::Twitch::StreamStarted.name

  def initialize(subscription:)
    @subscription = subscription
  end

  def view_template
    render Components::Card.new(class: "group/type flex flex-col gap-4", data: {feed_preview_scope: true}) do
      h2(class: "font-semibold") { t(".title") }
      render(Components::Callout.new) { callout_text }
      input(type: "hidden", name: "subscription[event_types][#{EVENT_TYPE}]", value: "1", autocomplete: "off")
      render Components::Feeds::EventTypeBody.new(
        subscription: @subscription,
        source: ::Feeds::TwitchCategory,
        event_type: EVENT_TYPE,
        event: @subscription.subscribed_events.find { |event| event.event_type == EVENT_TYPE },
        type_fields: Components::Feeds::TwitchCategory::TypeFields
      )
    end
  end

  private

  def callout_text
    @subscription.persisted? ? t(".top_streams") : "#{t(".top_streams")} #{t(".already_live")}"
  end
end

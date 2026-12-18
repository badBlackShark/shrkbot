# frozen_string_literal: true

class Components::Feeds::EventTypeSetting < Components::Base
  CARD = "group/type relative has-[[data-type-toggle]:checked]:border-accent-soft-bd"
  HEADER = "cursor-pointer list-none select-none py-4 pl-5 pr-20 [&::-webkit-details-marker]:hidden"

  def initialize(subscription:, source:, event_type:, event:, route_labels:, type_fields: nil)
    @subscription = subscription
    @source = source
    @event_type = event_type
    @event = event
    @route_labels = route_labels
    @type_fields = type_fields
  end

  def view_template
    render Components::Card.new(padding: :none, class: CARD, data: card_data) do
      details(data: {disclosure_target: "details"}) do
        header
        body
      end
      div(class: "absolute right-5 top-4") { toggle }
    end
  end

  private

  def card_data
    {controller: "disclosure", disclosure_key_value: storage_key, feed_preview_scope: true}
  end

  def header
    summary(class: HEADER, data: {action: "click->disclosure#toggle"}) do
      render(Components::SettingRow.new(label:, help: help_text, align: :title)) do
        span(class: "flex h-6 flex-none items-center") do
          render Components::Icon.new("caret-down", class: "dropdown-chevron size-4 text-text-muted")
        end
      end
      override_summary
    end
  end

  def override_summary
    return unless followed?

    render Components::Feeds::OverrideSummary.new(
      channel_id: @event.channel_override,
      role_id: @source.role_override_for(@subscription, @event_type),
      labels: @route_labels
    )
  end

  def key
    ::Feeds.event_key(@event_type)
  end

  def label
    t("components.feeds.event_types.#{key}.label")
  end

  def storage_key
    "feeds-message-#{@subscription.watch.external_id}-#{key}"
  end

  def help_text
    help_key = "components.feeds.event_types.#{key}.help"
    t(help_key) if I18n.exists?(help_key)
  end

  def followed?
    @event.present? && !@event.marked_for_destruction?
  end

  def toggle
    render Components::Toggle.new(
      name: "subscription[event_types][#{@event_type}]",
      checked: followed?,
      label:,
      data: {type_toggle: true, action: "change->disclosure#follow"}
    )
  end

  def body
    div(class: "px-5 pb-5") do
      render Components::Feeds::EventTypeBody.new(
        subscription: @subscription,
        source: @source,
        event_type: @event_type,
        event: @event,
        type_fields: @type_fields
      )
    end
  end
end

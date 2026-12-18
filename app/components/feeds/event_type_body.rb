# frozen_string_literal: true

class Components::Feeds::EventTypeBody < Components::Base
  def initialize(subscription:, source:, event_type:, event:, type_fields: nil)
    @subscription = subscription
    @source = source
    @event_type = event_type
    @event = event
    @type_fields = type_fields
  end

  def view_template
    div(class: "flex flex-col gap-4") do
      if @type_fields
        render(@type_fields.new(subscription: @subscription, event_type: @event_type, event: @event)) { message_fields }
      else
        render Components::Feeds::OverrideFields.new(subscription: @subscription, event_type: @event_type, event: @event)
        message_fields
      end
    end
  end

  private

  def message_fields
    render Components::Feeds::MessageFields.new(
      subscription: @subscription,
      source: @source,
      event_type: @event_type,
      event: @event
    )
  end
end

# frozen_string_literal: true

module Bot
  class BaseEvent
    include WithConnection

    class << self
      def on(*values, **attributes)
        if values.any?
          @discord_events = values
          @event_attributes = attributes
        end
        @discord_events ||= []
      end

      def discord_events
        on
      end

      def event_attributes
        @event_attributes ||= {}
      end

      def dispatch(event)
        new(event).call
      end

      def registrable
        discord_events.any?
      end
    end

    def initialize(event)
      @event = event
    end

    attr_reader :event

    def call
      with_connection { handle }
    rescue => e
      ErrorReporter.report(bot: event.bot, error: e, source: "event #{self.class.name}", guild_id:)
      nil
    end

    def handle
      raise AbstractMethodError, "#{self.class} must implement #handle"
    end

    private

    def guild_id
      return event.server_id if event.respond_to?(:server_id)

      event.server&.resolve_id if event.respond_to?(:server)
    end
  end
end

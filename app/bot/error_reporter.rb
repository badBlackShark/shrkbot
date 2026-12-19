# frozen_string_literal: true

module Bot
  module ErrorReporter
    module_function

    def report(bot:, error:, source:, guild_id: nil)
      track(error:, source:, guild_id:)
      OwnerNotifier.report(bot:, error:, source:, guild_id:)
    end

    def track(error:, source:, guild_id: nil)
      Rails.logger.error("[#{OwnerNotifier.location(source, guild_id)}] #{error.class}: #{error.message}")
      Rails.error.report(
        error,
        handled: true,
        severity: :error,
        source: "bot",
        context: {tags: {origin: source, guild_id:}.compact}
      )
    end
  end
end

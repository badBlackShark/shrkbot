# frozen_string_literal: true

module Feeds
  class TwitchCategory
    module StreamSample
      TTL = 1.minute

      def self.call(category_id, server_configuration:)
        streams = fetch(category_id)
        return unless streams

        followed = directly_followed(server_configuration, category_id)
        streams.map do |stream|
          {viewers: stream.viewer_count, language: stream.language, login: stream.user_login.downcase, followed: followed.include?(stream.user_id)}
        end
      end

      def self.fetch(category_id)
        CachedFetch.call(
          "feeds/twitch_category/stream_sample/#{category_id}",
          missing: "streams for Twitch category #{category_id}",
          ttl: TTL,
          failure_ttl: TTL
        ) { Integrations::Twitch::CategoryStreams.new.current(category_id) }
      end
      private_class_method :fetch

      def self.directly_followed(server_configuration, category_id)
        Subscription
          .for_source(Twitch)
          .demanding(%w[Integrations::Twitch::StreamStarted])
          .where(server_configuration:)
          .includes(:watch, :twitch_settings)
          .select { |subscription| subscription.settings.accepts_category?(category_id) }
          .to_set { |subscription| subscription.watch.external_id }
      end
      private_class_method :directly_followed
    end
  end
end

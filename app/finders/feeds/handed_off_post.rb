# frozen_string_literal: true

module Finders
  module Feeds
    class HandedOffPost
      def self.call(subscription:, event:)
        ::Feeds::Post
          .joins(:subscription)
          .where(feed_subscriptions: {server_configuration_id: subscription.server_configuration_id})
          .where(story_key: event.story_key, channel_id: subscription.channel_for(event.type))
          .where.not(message_id: nil)
          .where.not(subscription_id: subscription.id)
          .includes(subscription: [:watch, :twitch_settings, :twitch_category_settings])
          .find { |post| !post.subscription.source.accepts?(post.subscription, event) }
      end
    end
  end
end

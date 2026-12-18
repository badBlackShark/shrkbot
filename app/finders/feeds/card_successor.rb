# frozen_string_literal: true

module Finders
  module Feeds
    class CardSuccessor
      def self.call(post:, event:)
        new(post:, event:).call
      end

      def initialize(post:, event:)
        @post = post
        @event = event
      end

      def call
        candidates.find { |candidate| ::Feeds::StoryPick.new(subscription: candidate, event: @event).eligible? }
      end

      private

      def candidates
        AnnouncedSubscriptions.call(event: @event)
          .posting_to(@post.channel_id, @post.subscription.source.post_type(@event.type))
          .where(server_configuration_id: @post.subscription.server_configuration_id)
          .where.not(id: @post.subscription_id)
          .where.not(id: ::Feeds::Post.where(story_key: @post.story_key).where.not(message_id: nil).select(:subscription_id))
          .preload(:watch, :subscribed_events, :twitch_settings, :twitch_category_settings)
      end
    end
  end
end

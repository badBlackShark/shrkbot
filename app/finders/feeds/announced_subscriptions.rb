# frozen_string_literal: true

module Finders
  module Feeds
    class AnnouncedSubscriptions
      def self.call(event:)
        ::Feeds.sources
          .select { |source| source.announced_types.include?(event.type) }
          .map { |source| source.subscriptions_for(event).demanding(source.post_type(event.type)) }
          .reduce(:or)
      end
    end
  end
end

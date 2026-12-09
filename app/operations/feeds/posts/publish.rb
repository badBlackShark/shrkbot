# frozen_string_literal: true

module Ops
  module Feeds
    module Posts
      class Publish < ApplicationOperation
        self.transactional = false

        receives :subscription, :event

        def call
          ::Feeds::StoryLock.hold(subscription.server_configuration, event.story_key) do
            next ok if subscription.posts.exists?(story_key: event.story_key)

            previous = Finders::Feeds::HandedOffPost.call(subscription:, event:)
            next Create.call(subscription:, event:) unless previous
            next ok unless event.latest_in_story?
            next ok if HandOff.call(post: previous, subscription:, event:).value

            Create.call(subscription:, event:)
          end
        end
      end
    end
  end
end

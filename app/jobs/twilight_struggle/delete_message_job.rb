# frozen_string_literal: true

module TwilightStruggle
  class DeleteMessageJob < ApplicationJob
    include PostsToDiscord

    queue_as :default

    discard_on "Discordrb::Errors::UnknownMessage"

    def perform(channel_id, message_id)
      Bot::Discord::Components.delete_message(channel_id, message_id)
    end
  end
end

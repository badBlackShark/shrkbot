# frozen_string_literal: true

module Lfg
  class StartJob < ApplicationJob
    include PostsToDiscord

    PING_GRACE = 10.minutes

    queue_as :default

    discard_on "Discordrb::Errors::UnknownMessage"

    def perform(channel_id, message_id)
      json = fetch(channel_id, message_id)
      state = json && Lfg::PostMessage.parse(json)
      return if state.nil? || state[:joiner_ids].empty?
      return log_late(message_id) if Time.current > Time.zone.at(state[:start_ts]) + PING_GRACE

      ping_id = re_ping(channel_id, message_id, state[:joiner_ids])
      record_ping(message_id, ping_id)
    end

    private

    def fetch(channel_id, message_id)
      JSON.parse(Discordrb::API::Channel.message(Bot::Config.rest_token, channel_id, message_id))
    end

    def re_ping(channel_id, message_id, joiner_ids)
      announcement = "The game you joined is starting now! #{Lfg::Mentions.list(joiner_ids)}"
      Bot::Discord::Components.create_with_subject(
        channel_id:,
        reply_to_id: message_id,
        subject: announcement,
        allowed_mentions: {parse: [], users: joiner_ids},
        rendered: Bot::Discord::Components.container([Bot::Discord::Components.text(announcement)]),
        nonce: discord_nonce
      )
    end

    def log_late(message_id)
      Rails.logger.info { "#{self.class} skipped the start ping for #{message_id}: the game started more than #{PING_GRACE.inspect} ago." }
    end

    def record_ping(message_id, ping_id)
      record = Lfg::Message.find_by(message_id:)
      Ops::Lfg::Message::Update.call(message: record, start_ping_id: ping_id) if record
    rescue => e
      Rails.error.report(e)
    end
  end
end

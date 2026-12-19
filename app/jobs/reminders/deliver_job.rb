# frozen_string_literal: true

module Reminders
  class DeliverJob < ApplicationJob
    include ActionView::Helpers::DateHelper
    include PostsToDiscord

    queue_as :default

    discard_on "Discordrb::Errors::UnknownChannel", "Discordrb::Errors::NoPermission", "Discordrb::Errors::UnknownUser" do |job, _error|
      reminder = Reminders::Reminder.find_by(id: job.arguments.first)
      Ops::Reminders::Delete.call(reminder:) if reminder
    end

    def perform(reminder_id)
      reminder = Reminders::Reminder.find_by(id: reminder_id)
      return unless reminder

      deliver(reminder)
      forget(reminder)
    end

    private

    def deliver(reminder)
      channel_id = deliver_via_dm?(reminder) ? Bot::Discord::Components.dm_channel_id(reminder.user_id) : reminder.channel_id
      Bot::Discord::Components.create_with_subject(
        channel_id:,
        subject: subject(reminder),
        rendered: message(reminder),
        allowed_mentions: {parse: [], users: [reminder.user_id]},
        nonce: discord_nonce
      )
    end

    def forget(reminder)
      Ops::Reminders::Delete.call(reminder:)
    rescue => e
      Rails.error.report(e)
    end

    def subject(reminder)
      "Reminder: #{reminder.message} <@#{reminder.user_id}>"
    end

    def message(reminder)
      Bot::Discord::Components.container([Bot::Discord::Components.text(content(reminder))])
    end

    def deliver_via_dm?(reminder)
      return true if reminder.deliver_via_dm
      return false unless reminder.server_id

      ServerConfiguration.find_by(discord_id: reminder.server_id)&.force_dm_reminders || false
    end

    def content(reminder)
      ago = distance_of_time_in_words(reminder.created_at, reminder.remind_at)
      "<@#{reminder.user_id}>, you asked me #{ago} ago to remind you:\n> #{reminder.message}"
    end
  end
end

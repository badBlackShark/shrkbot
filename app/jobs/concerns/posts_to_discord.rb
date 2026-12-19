# frozen_string_literal: true

module PostsToDiscord
  extend ActiveSupport::Concern

  included do
    include ReportsExhaustion

    discard_on "Discordrb::Errors::UnknownChannel"
    discard_on "Discordrb::Errors::NoPermission"
  end

  private

  def discord_nonce
    Bot::Discord::IdempotentCreate.nonce(job_id)
  end
end

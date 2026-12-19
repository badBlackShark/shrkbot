# frozen_string_literal: true

module Bot
  module Discord
    module Components
      CONTAINER = 17
      TEXT_DISPLAY = 10
      SEPARATOR = 14
      MEDIA_GALLERY = 12
      SECTION = 9
      THUMBNAIL = 11
      ACTION_ROW = 1
      BUTTON = 2
      BUTTON_PRIMARY = 1
      BUTTON_SECONDARY = 2
      BUTTON_SUCCESS = 3
      BUTTON_DANGER = 4
      BUTTON_LINK = 5
      COMPONENTS_V2 = 1 << 15
      SUPPRESS_NOTIFICATIONS = 1 << 12

      module_function

      def action_row(components)
        {type: ACTION_ROW, components:}
      end

      def button(custom_id:, label:, style: BUTTON_PRIMARY)
        {type: BUTTON, style:, label:, custom_id:}
      end

      def link_button(url:, label:)
        {type: BUTTON, style: BUTTON_LINK, url:, label:}
      end

      def container(blocks, accent_color: Config::ACCENT_COLOR, buttons: [], lead: nil)
        components = []
        components << text(lead) if lead
        components << {type: CONTAINER, accent_color:, components: blocks}
        components << action_row(buttons) if buttons.any?
        {components:, flags: COMPONENTS_V2}
      end

      def text(body)
        {type: TEXT_DISPLAY, content: body}
      end

      def separator
        {type: SEPARATOR, divider: true}
      end

      def section(blocks, accessory:)
        {type: SECTION, components: blocks, accessory:}
      end

      def thumbnail(url)
        {type: THUMBNAIL, media: {url:}}
      end

      def media_gallery(urls)
        {type: MEDIA_GALLERY, items: urls.map { |url| {media: {url:}} }}
      end

      def create_message(channel_id:, content:, allowed_mentions:, reply_to_id: nil, attachments: nil, flags: nil, nonce: IdempotentCreate.nonce)
        response = IdempotentCreate.call do
          attachments&.each(&:rewind)
          Discordrb::API::Channel.create_message(
            Bot::Config.rest_token,
            channel_id,
            content,
            false,
            nil,
            nonce,
            attachments,
            allowed_mentions,
            reply_to_id && {message_id: reply_to_id},
            nil,
            flags,
            true
          )
        end
        JSON.parse(response)["id"]
      end

      def create_with_subject(channel_id:, subject:, rendered:, allowed_mentions:, reply_to_id: nil, fallback: nil, attachments: nil, nonce: IdempotentCreate.nonce)
        message_id = create_message(channel_id:, content: subject, allowed_mentions:, reply_to_id:, attachments:, nonce:)
        apply_fallback(channel_id, message_id, fallback) unless convert_to_v2(channel_id, message_id, rendered)
        message_id
      end

      def apply_fallback(channel_id, message_id, fallback)
        return unless fallback

        edit_content(channel_id, message_id, fallback)
      rescue => e
        Rails.logger.warn("[Components] message #{message_id} kept its subject, the fallback edit failed: #{e.class}: #{e.message}")
      end
      private_class_method :apply_fallback

      def dm_channel_id(user_id)
        JSON.parse(Discordrb::API::User.create_pm(Bot::Config.rest_token, user_id))["id"]
      end

      def send_to(channel, rendered, allowed_mentions: nil, attachments: nil, subject: nil, silent: false)
        quiet = silent ? SUPPRESS_NOTIFICATIONS : 0
        unless subject
          return channel.send_message(nil, false, nil, attachments, allowed_mentions, nil, rendered[:components], rendered[:flags] | quiet)
        end

        message = channel.send_message(subject, false, nil, attachments, allowed_mentions, nil, nil, quiet)
        convert_to_v2(channel.id, message.id, rendered, mention_users(allowed_mentions))
        message
      end

      def mention_users(allowed_mentions)
        {parse: [], users: Array(allowed_mentions && allowed_mentions[:users])}
      end
      private_class_method :mention_users

      def edit(channel_id:, message_id:, rendered:, allowed_mentions: {parse: []})
        Discordrb::API::Channel.edit_message(
          Bot::Config.rest_token,
          channel_id,
          message_id,
          nil,
          allowed_mentions,
          nil,
          rendered[:components],
          rendered[:flags]
        )
      end

      def convert_to_v2(channel_id, message_id, rendered, allowed_mentions = {parse: []})
        edit(channel_id:, message_id:, rendered:, allowed_mentions:)
        true
      rescue => e
        Rails.logger.warn("[Components] message #{message_id} left as plain text: #{e.class}: #{e.message}")
        false
      end

      def edit_content(channel_id, message_id, content)
        Discordrb::API::Channel.edit_message(Bot::Config.rest_token, channel_id, message_id, content, {parse: []})
      end

      def delete_message(channel_id, message_id)
        Discordrb::API::Channel.delete_message(Bot::Config.rest_token, channel_id, message_id)
      end
    end
  end
end

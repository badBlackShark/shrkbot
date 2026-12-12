# frozen_string_literal: true

module Feeds
  class TwitchCategory
    class PreviewSamples < Feeds::Twitch::PreviewSamples
      def initialize(watch_name:, event_type:)
        super(watch_name: I18n.t("components.feeds.twitch_category.preview_samples.streamer"), event_type:)
        @category_name = watch_name
      end

      private

      def value(name)
        case name.to_s
        when "category" then @category_name
        when "title" then I18n.t("components.feeds.twitch_category.preview_samples.title")
        else super
        end
      end

      def samples_key
        :twitch
      end
    end
  end
end

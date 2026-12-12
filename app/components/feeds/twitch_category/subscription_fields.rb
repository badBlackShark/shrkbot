# frozen_string_literal: true

class Components::Feeds::TwitchCategory::SubscriptionFields < Components::Base
  def initialize(subscription:)
    @subscription = subscription
  end

  def view_template
    div(class: "contents", data: {controller: "feed-preview"}) do
      render Components::Feeds::DestinationCard.new(subscription: @subscription)
      render Components::Feeds::TwitchCategory::LiveCard.new(subscription: @subscription)
      render Components::Feeds::TwitchCategory::FiltersCard.new(subscription: @subscription)
    end
  end
end

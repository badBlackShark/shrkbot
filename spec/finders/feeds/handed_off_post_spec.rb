# frozen_string_literal: true

require "rails_helper"

RSpec.describe Finders::Feeds::HandedOffPost do
  include_context "with a stream moving between followed categories"

  subject(:handed_off) { described_class.call(subscription: follow_b, event:) }

  let(:event) { updated_to_b }

  it { is_expected.to eq(card_of_a) }

  context "when the other follow posts to another channel" do
    let(:channel_b) { 666_000 }

    it { is_expected.to be_nil }
  end

  context "when the card belongs to another server" do
    before do
      follow_a.update!(server_configuration: create(:server_configuration))
    end

    it { is_expected.to be_nil }
  end

  context "when the follow that holds the card still accepts the stream" do
    let(:event) { create(:twitch_stream_updated_event, watch: stream_watch, session:, category_id: "cat-a", occurred_at: 1.minute.from_now) }

    it { is_expected.to be_nil }
  end

  context "when the holder has no message" do
    before do
      card_of_a.update!(message_id: nil)
    end

    it { is_expected.to be_nil }
  end
end

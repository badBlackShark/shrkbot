# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Ops::Feeds::Posts::Revise, "handing a live card over" do
  subject(:result) { described_class.call(post: card_of_a, event:) }

  include_context "with a stream moving between followed categories"
  include StoryLockInterleaving

  let(:event) { updated_to_b }
  let(:new_card) { Feeds::TwitchCategory.announcement(event: updated_to_b, subscription: follow_b).card }

  context "when another follow of the server takes the stream in, posting to the same channel" do
    it "edits the card with the new owner's settings instead of writing the switched-away summary" do
      result

      expect(Bot::Discord::Components).to have_received(:edit).once.with(channel_id: 555_000, message_id: 777_000, rendered: new_card)
      expect(follow_b.posts.pluck(:message_id)).to eq([777_000])
      expect(card_of_a.reload).to have_attributes(message_id: nil, retracted_at: nil)
    end

    context "when the old follow deletes its card on switching away" do
      before do
        follow_a.settings.update!(switched_away: "delete")
      end

      it "deletes nothing and pings nobody" do
        result

        expect(Bot::Discord::Components).not_to have_received(:delete_message)
        expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
      end
    end
  end

  context "when the follow that takes the stream in posts to another channel" do
    let(:channel_b) { 666_000 }
    let(:switched_card) { Feeds::Twitch::SwitchedAnnouncement.new(event:, subscription: follow_a).card }

    it "settles the old card as usual and leaves the other follow to post" do
      result

      expect(Bot::Discord::Components).to have_received(:edit).once.with(channel_id: 555_000, message_id: 777_000, rendered: switched_card)
      expect(card_of_a.reload.message_id).to eq(777_000)
      expect(follow_b.posts).to be_empty
    end
  end

  context "when nobody takes the stream in" do
    before do
      follow_b.destroy!
    end

    it "settles the old card as usual" do
      result

      expect(Bot::Discord::Components).to have_received(:edit).once
      expect(card_of_a.reload.message_id).to eq(777_000)
    end
  end

  context "when a newer event arrives between the first check and the lock" do
    let(:back_in_a) { create(:twitch_stream_updated_event, watch: stream_watch, session:, category_id: "cat-a", occurred_at: 1.minute.from_now) }

    before do
      run_before_the_story_lock(-> { back_in_a })
    end

    it "neither hands the card over nor settles it, since the newer event decides" do
      result

      expect(Bot::Discord::Components).not_to have_received(:edit)
      expect(Bot::Discord::Components).not_to have_received(:delete_message)
      expect(card_of_a.reload.message_id).to eq(777_000)
      expect(follow_b.posts).to be_empty
    end
  end

  context "when the stream ended" do
    let!(:ended) { create(:twitch_stream_ended_event, watch: stream_watch, session:, category_id: "cat-b", occurred_at: 1.minute.from_now) }
    let(:event) { ended }

    before do
      follow_a.settings.update!(live_end_mode: "mark_ended")
    end

    it "ends the card of the follow that holds it and hands nothing over" do
      result

      expect(Bot::Discord::Components).to have_received(:edit).once.with(hash_including(channel_id: 555_000, message_id: 777_000))
      expect(card_of_a.reload.message_id).to eq(777_000)
      expect(follow_b.posts).to be_empty
    end
  end

  context "when the stream returns to the first category" do
    let(:back_in_a) { create(:twitch_stream_updated_event, watch: stream_watch, session:, category_id: "cat-a", occurred_at: 1.minute.from_now) }
    let(:card_of_b) { follow_b.posts.find_by!(story_key:) }

    before do
      described_class.call(post: card_of_a, event: updated_to_b)
    end

    context "when the revision for the return runs" do
      subject(:moved_back) { described_class.call(post: card_of_b, event: back_in_a) }

      it "moves the card back by an edit, without a second ping for the first follow" do
        moved_back

        expect(Bot::Discord::Components).to have_received(:edit).twice
        expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
        expect(card_of_a.reload.message_id).to eq(777_000)
        expect(card_of_b.reload.message_id).to be_nil
      end
    end

    context "when the announcement for the return arrives" do
      subject(:announced) { Feeds::PostJob.perform_now(follow_a, back_in_a) }

      it "does not post for the first follow" do
        announced

        expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
      end
    end
  end

  context "when the stream returns to a follow that deleted its card on switching away" do
    subject(:revived) { described_class.call(post: card_of_a, event: back_in_a) }

    let(:back_in_a) { create(:twitch_stream_updated_event, watch: stream_watch, session:, category_id: "cat-a", occurred_at: 1.minute.from_now) }
    let(:card_of_b) { create(:feed_post, subscription: follow_b, story_key:, channel_id: 555_000, message_id: 888_000) }
    let(:holders) { Feeds::Post.where(story_key:).where.not(message_id: nil).pluck(:subscription_id, :message_id) }

    before do
      card_of_a.update!(message_id: nil, retracted_at: 5.minutes.ago)
      card_of_b
      back_in_a
    end

    it "takes the other follow's card over instead of posting a second one" do
      revived

      expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
      expect(holders).to eq([[follow_a.id, 888_000]])
    end

    context "when the other follow's revision gets in before the lock" do
      before do
        run_before_the_story_lock(-> { described_class.call(post: card_of_b, event: back_in_a) })
      end

      it "still leaves one card, held by the returning follow" do
        revived

        expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
        expect(holders).to eq([[follow_a.id, 888_000]])
      end
    end

    context "when no other follow holds a card for the stream" do
      let(:card_of_b) { nil }

      it "posts the card again, silently" do
        revived

        expect(Bot::Discord::Components).to have_received(:create_with_subject).once
        expect(holders).to eq([[follow_a.id, 888_000]])
      end
    end
  end
end

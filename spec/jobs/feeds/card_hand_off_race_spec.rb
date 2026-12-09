# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe "A stream moving between followed categories" do
  include_context "with a stream moving between followed categories"
  include StoryLockInterleaving

  let(:post_job) { -> { Feeds::PostJob.perform_now(follow_b, updated_to_b) } }
  let(:revise) { -> { Ops::Feeds::Posts::Revise.call(post: card_of_a, event: updated_to_b) } }
  let(:holders) { Feeds::Post.where(story_key:).where.not(message_id: nil).pluck(:subscription_id) }

  before do
    ActiveJob::Base.queue_adapter.enqueued_jobs.clear
  end

  shared_examples "one card moved" do
    it "keeps one message and moves it to the follow that took the stream in" do
      run

      expect(ActiveJob::Base.queue_adapter.enqueued_jobs).to be_empty
      expect(Bot::Discord::Components).to have_received(:edit).once
      expect(Bot::Discord::Components).not_to have_received(:create_with_subject)
      expect(Bot::Discord::Components).not_to have_received(:delete_message)
      expect(holders).to eq([follow_b.id])
    end
  end

  context "when the revision gets in between the announcement's checks and its lock" do
    subject(:run) { post_job.call }

    before do
      run_before_the_story_lock(revise)
    end

    it_behaves_like "one card moved"
  end

  context "when the announcement gets in between the revision's read and its lock" do
    subject(:run) { revise.call }

    before do
      run_before_the_story_lock(post_job)
    end

    it_behaves_like "one card moved"
  end
end

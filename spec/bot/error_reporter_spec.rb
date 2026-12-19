# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bot::ErrorReporter do
  describe ".report" do
    subject(:report) { described_class.report(bot:, error:, source: "command /probe") }

    let(:bot) { double("bot") }
    let(:error) { RuntimeError.new("boom") }

    before do
      allow(Rails.error).to receive(:report)
      allow(Bot::OwnerNotifier).to receive(:report)
    end

    it "hands the error to the Rails error reporter as a handled bot error tagged with where it came from" do
      report
      expect(Rails.error).to have_received(:report).with(
        error,
        handled: true,
        severity: :error,
        source: "bot",
        context: {tags: {origin: "command /probe"}}
      )
    end

    it "still DMs the owner" do
      report
      expect(Bot::OwnerNotifier).to have_received(:report).with(bot:, error:, source: "command /probe", guild_id: nil)
    end

    context "with the guild the error hit" do
      subject(:report) { described_class.report(bot:, error:, source: "command /probe", guild_id: 555) }

      it "tags the report with the guild, so the issue names the server" do
        report
        expect(Rails.error).to have_received(:report).with(error, hash_including(context: {tags: {origin: "command /probe", guild_id: 555}}))
      end

      it "names the guild in the owner DM" do
        report
        expect(Bot::OwnerNotifier).to have_received(:report).with(bot:, error:, source: "command /probe", guild_id: 555)
      end
    end
  end

  describe ".track" do
    subject(:track) { described_class.track(error:, source: "autocomplete /probe") }

    let(:error) { RuntimeError.new("boom") }

    before do
      allow(Rails.error).to receive(:report)
      allow(Bot::OwnerNotifier).to receive(:report)
    end

    it "hands the error to the Rails error reporter tagged with where it came from" do
      track
      expect(Rails.error).to have_received(:report).with(
        error,
        handled: true,
        severity: :error,
        source: "bot",
        context: {tags: {origin: "autocomplete /probe"}}
      )
    end

    it "leaves the owner alone, because autocomplete runs on every keystroke" do
      track
      expect(Bot::OwnerNotifier).not_to have_received(:report)
    end
  end
end

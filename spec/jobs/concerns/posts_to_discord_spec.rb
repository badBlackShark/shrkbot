# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe PostsToDiscord do
  subject(:attempt) { ActiveJob::Base.execute(job_class.new.serialize) }

  let(:job_class) do
    failure = error
    Class.new(ApplicationJob) do
      include PostsToDiscord

      define_singleton_method(:name) { "PostingJob" }
      define_method(:perform) { raise failure }
    end
  end

  before do
    allow(ReportExhaustedJob).to receive(:perform_later)
    stub_const("PostingJob", job_class)
  end

  context "when Discord fails for a reason a retry can fix" do
    let(:error) { RestClient::GatewayTimeout.new(nil, 504) }

    it "retries" do
      expect { attempt }.to have_enqueued_job(job_class)
    end
  end

  context "when the channel is gone" do
    let(:error) { Discordrb::Errors::UnknownChannel.new("Unknown Channel") }

    it "discards without retrying or reporting" do
      expect { attempt }.not_to have_enqueued_job(job_class)
      expect(ReportExhaustedJob).not_to have_received(:perform_later)
    end
  end

  context "when shrkbot lacks the permission" do
    let(:error) { Discordrb::Errors::NoPermission.new("Missing Permissions") }

    it "discards without retrying or reporting" do
      expect { attempt }.not_to have_enqueued_job(job_class)
      expect(ReportExhaustedJob).not_to have_received(:perform_later)
    end
  end
end

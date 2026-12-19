# frozen_string_literal: true

require "rails_helper"
require "discordrb"

RSpec.describe Bot::Discord::Components do
  describe ".action_row" do
    subject(:row) { described_class.action_row([button]) }

    let(:button) { described_class.button(custom_id: "mod:confirm:abc", label: "Confirm scam") }

    it "wraps the components in an action row block" do
      expect(row).to eq(type: described_class::ACTION_ROW, components: [button])
    end
  end

  describe ".create_message" do
    subject(:create_message) { described_class.create_message(channel_id: 20, content: "hello", allowed_mentions:, reply_to_id:) }

    let(:allowed_mentions) { {parse: [], users: [1]} }
    let(:reply_to_id) { nil }

    before do
      allow(Bot::Config).to receive(:token).and_return("tok")
      allow(Discordrb::API::Channel).to receive(:create_message).and_return({id: "7"}.to_json)
    end

    it "returns the created message's id" do
      expect(create_message).to eq("7")
    end

    it "passes content and allowed_mentions through" do
      expect(Discordrb::API::Channel).to receive(:create_message) do |_token, channel_id, content, _tts, _embeds, _nonce, _attachments, mentions, _message_reference, _components, _flags|
        expect(channel_id).to eq(20)
        expect(content).to eq("hello")
        expect(mentions).to eq(allowed_mentions)
        {id: "7"}.to_json
      end
      create_message
    end

    it "omits the message_reference when reply_to_id is not given" do
      expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
        expect(args[8]).to be_nil
        {id: "7"}.to_json
      end
      create_message
    end

    it "sends no attachments by default" do
      expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
        expect(args[6]).to be_nil
        {id: "7"}.to_json
      end
      create_message
    end

    context "with attachments" do
      subject(:create_message) { described_class.create_message(channel_id: 20, content: "hello", allowed_mentions:, attachments:) }

      let(:attachments) { [Bot::Discord::FileUpload.new("bytes", "img.webp")] }

      it "uploads them with the message" do
        expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
          expect(args[6]).to eq(attachments)
          {id: "7"}.to_json
        end
        create_message
      end
    end

    it "enforces a nonce, so Discord drops a retried create that already landed" do
      expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
        expect(args[5]).to be_present
        expect(args[11]).to be(true)
        {id: "7"}.to_json
      end
      create_message
    end

    context "with flags" do
      subject(:create_message) { described_class.create_message(channel_id: 20, content: "hello", allowed_mentions:, flags: described_class::SUPPRESS_NOTIFICATIONS) }

      it "sends them with the message" do
        expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
          expect(args[10]).to eq(described_class::SUPPRESS_NOTIFICATIONS)
          {id: "7"}.to_json
        end
        create_message
      end
    end

    context "with a nonce" do
      subject(:create_message) { described_class.create_message(channel_id: 20, content: "hello", allowed_mentions:, nonce: "job-nonce") }

      it "sends it, so a retried job's create is dropped if its first run landed" do
        expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
          expect(args[5]).to eq("job-nonce")
          {id: "7"}.to_json
        end
        create_message
      end
    end

    context "when Discord is unavailable on the first attempt" do
      let(:nonces) { [] }

      before do
        allow(Bot::Discord::IdempotentCreate).to receive(:sleep)
        calls = 0
        allow(Discordrb::API::Channel).to receive(:create_message) do |*args|
          nonces << args[5]
          calls += 1
          raise RestClient::GatewayTimeout.new(nil, 504) if calls == 1

          {id: "7"}.to_json
        end
      end

      it "retries under the same nonce, so Discord drops the retry if the first attempt landed" do
        expect(create_message).to eq("7")
        expect(nonces.size).to eq(2)
        expect(nonces.uniq.size).to eq(1)
      end
    end

    context "when Discord is unavailable on the first attempt of an upload" do
      subject(:create_message) { described_class.create_message(channel_id: 20, content: "hello", allowed_mentions:, attachments:) }

      let(:attachments) { [Bot::Discord::FileUpload.new("bytes", "img.webp")] }
      let(:uploaded) { [] }

      before do
        allow(Bot::Discord::IdempotentCreate).to receive(:sleep)
        calls = 0
        allow(Discordrb::API::Channel).to receive(:create_message) do |*args|
          uploaded << args[6].first.read
          calls += 1
          raise JSON::ParserError, "unexpected character: '<!DOCTYPE'" if calls == 1

          {id: "7"}.to_json
        end
      end

      it "uploads the whole file again on the retry" do
        expect(create_message).to eq("7")
        expect(uploaded).to eq(%w[bytes bytes])
      end
    end

    context "with a reply_to_id" do
      let(:reply_to_id) { 500 }

      it "sets message_reference to the replied-to message id" do
        expect(Discordrb::API::Channel).to receive(:create_message) do |*args|
          expect(args[8]).to eq({message_id: 500})
          {id: "7"}.to_json
        end
        create_message
      end
    end
  end

  describe ".create_with_subject" do
    subject(:create_with_subject) do
      described_class.create_with_subject(
        channel_id: 20,
        subject: "hello there",
        rendered:,
        allowed_mentions:,
        reply_to_id: 500,
        fallback:,
        attachments:,
        nonce: "job-nonce"
      )
    end

    let(:rendered) { described_class.container([described_class.text("hi")]) }
    let(:allowed_mentions) { {parse: [], users: [1]} }
    let(:fallback) { nil }
    let(:attachments) { [Bot::Discord::FileUpload.new("bytes", "img.webp")] }

    before do
      allow(Bot::Config).to receive(:token).and_return("tok")
      allow(Discordrb::API::Channel).to receive(:create_message).and_return({id: 99}.to_json)
      allow(Discordrb::API::Channel).to receive(:edit_message)
      allow(described_class).to receive(:create_message).and_call_original
    end

    it "creates the plain message with the subject, allowed_mentions, reply reference, attachments and nonce" do
      create_with_subject

      expect(described_class).to have_received(:create_message).with(
        channel_id: 20,
        content: "hello there",
        allowed_mentions:,
        reply_to_id: 500,
        attachments:,
        nonce: "job-nonce"
      )
    end

    it "converts it into the rendered container with mentions suppressed" do
      create_with_subject

      expect(Discordrb::API::Channel).to have_received(:edit_message).with(
        "Bot tok",
        20,
        99,
        nil,
        {parse: []},
        nil,
        rendered[:components],
        rendered[:flags]
      )
    end

    it "returns the new message id" do
      expect(create_with_subject).to eq(99)
    end

    context "with a fallback and a successful conversion" do
      let(:fallback) { "hello there https://example.test" }

      it "leaves the converted message alone" do
        create_with_subject

        expect(Discordrb::API::Channel).to have_received(:edit_message).once
      end
    end

    context "when the conversion fails" do
      before do
        allow(Discordrb::API::Channel).to receive(:edit_message).with("Bot tok", 20, 99, nil, any_args).and_raise("500 oops")
      end

      it "leaves the plain subject standing when there is no fallback" do
        create_with_subject

        expect(Discordrb::API::Channel).to have_received(:edit_message).once
      end

      context "with a fallback" do
        let(:fallback) { "hello there https://example.test" }

        it "edits the plain message to the fallback" do
          create_with_subject

          expect(Discordrb::API::Channel).to have_received(:edit_message).with(
            "Bot tok",
            20,
            99,
            "hello there https://example.test",
            {parse: []}
          )
        end

        context "when the fallback edit fails too" do
          before do
            allow(Discordrb::API::Channel).to receive(:edit_message).with("Bot tok", 20, 99, fallback, any_args).and_raise("500 again")
          end

          it "still returns the message id" do
            expect(create_with_subject).to eq(99)
          end
        end
      end
    end

    context "when the create fails" do
      before do
        allow(Discordrb::API::Channel).to receive(:create_message).and_raise(Discordrb::Errors::NoPermission)
      end

      it "raises" do
        expect { create_with_subject }.to raise_error(Discordrb::Errors::NoPermission)
      end
    end
  end

  describe ".dm_channel_id" do
    subject(:dm_channel_id) { described_class.dm_channel_id(10) }

    before do
      allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
      allow(Discordrb::API::User).to receive(:create_pm).and_return({id: 77}.to_json)
    end

    it "opens the DM channel with the user and returns its id" do
      expect(dm_channel_id).to eq(77)
      expect(Discordrb::API::User).to have_received(:create_pm).with("Bot tok", 10)
    end
  end

  describe ".edit_content" do
    subject(:edit_content) { described_class.edit_content(20, 30, "hello") }

    before do
      allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
      allow(Discordrb::API::Channel).to receive(:edit_message)
    end

    it "edits the message with the given content, suppressing mention re-parsing" do
      edit_content
      expect(Discordrb::API::Channel).to have_received(:edit_message).with(
        "Bot tok",
        20,
        30,
        "hello",
        {parse: []}
      )
    end

    context "when the edit raises" do
      before do
        allow(Discordrb::API::Channel).to receive(:edit_message).and_raise(Discordrb::Errors::UnknownMessage.new("Unknown Message"))
      end

      it "propagates the error" do
        expect { edit_content }.to raise_error(Discordrb::Errors::UnknownMessage)
      end
    end
  end

  describe ".edit" do
    subject(:edit) { described_class.edit(channel_id: 20, message_id: 30, rendered:) }

    let(:rendered) { described_class.container([described_class.text("hello")]) }

    before do
      allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
      allow(Discordrb::API::Channel).to receive(:edit_message)
    end

    it "replaces the components and flags, mentioning nobody" do
      edit

      expect(Discordrb::API::Channel).to have_received(:edit_message).with(
        "Bot tok",
        20,
        30,
        nil,
        {parse: []},
        nil,
        rendered[:components],
        rendered[:flags]
      )
    end

    context "when Discord raises" do
      before do
        allow(Discordrb::API::Channel).to receive(:edit_message).and_raise(Discordrb::Errors::UnknownMessage.new("Unknown Message"))
      end

      it "propagates the error" do
        expect { edit }.to raise_error(Discordrb::Errors::UnknownMessage)
      end
    end
  end

  describe ".convert_to_v2" do
    subject(:convert_to_v2) { described_class.convert_to_v2(20, 30, rendered) }

    let(:rendered) { described_class.container([described_class.text("hello")]) }

    before do
      allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
      allow(Discordrb::API::Channel).to receive(:edit_message)
    end

    it "returns true when the conversion succeeds, whatever the API call returns" do
      expect(convert_to_v2).to be(true)
    end

    context "when the edit raises" do
      before do
        allow(Discordrb::API::Channel).to receive(:edit_message).and_raise("500 oops")
      end

      it "returns false, so a caller can fall back" do
        expect(convert_to_v2).to be(false)
      end
    end
  end

  describe ".delete_message" do
    subject(:delete_message) { described_class.delete_message(20, 30) }

    before do
      allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
      allow(Discordrb::API::Channel).to receive(:delete_message)
    end

    it "issues the delete against the given channel and message" do
      delete_message
      expect(Discordrb::API::Channel).to have_received(:delete_message).with("Bot tok", 20, 30)
    end

    context "when the delete raises" do
      before do
        allow(Discordrb::API::Channel).to receive(:delete_message).and_raise(Discordrb::Errors::UnknownMessage.new("Unknown Message"))
      end

      it "propagates the error" do
        expect { delete_message }.to raise_error(Discordrb::Errors::UnknownMessage)
      end
    end
  end

  describe ".send_to" do
    subject(:send_to) { described_class.send_to(channel, rendered, attachments:) }

    let(:rendered) { described_class.container([described_class.text("hello")]) }
    let(:channel) { double("channel", send_message: nil) }
    let(:attachments) { nil }

    it "passes nil for attachments when none given" do
      expect(channel).to receive(:send_message) do |_content, _tts, _embed, sent_attachments, *_rest|
        expect(sent_attachments).to be_nil
      end
      send_to
    end

    it "does not edit the message when no subject is given" do
      expect(Discordrb::API::Channel).not_to receive(:edit_message)
      send_to
    end

    context "when silent" do
      subject(:send_to) { described_class.send_to(channel, rendered, silent: true) }

      it "adds the suppress-notifications flag to the components flag" do
        expect(channel).to receive(:send_message) do |*args|
          expect(args[7]).to eq(described_class::COMPONENTS_V2 | described_class::SUPPRESS_NOTIFICATIONS)
        end
        send_to
      end
    end

    context "with attachments" do
      let(:attachments) { [Bot::Discord::FileUpload.new("bytes", "img.png")] }

      it "forwards them" do
        expect(channel).to receive(:send_message) do |_content, _tts, _embed, sent_attachments, *_rest|
          expect(sent_attachments).to eq(attachments)
        end
        send_to
      end
    end

    context "with a subject" do
      subject(:send_to) { described_class.send_to(channel, rendered, subject: "reminder: hello") }

      let(:message) { double("message", id: 30) }
      let(:channel) { double("channel", id: 20, send_message: message) }

      before do
        allow(Bot::Config).to receive(:rest_token).and_return("Bot tok")
        allow(Discordrb::API::Channel).to receive(:edit_message)
      end

      it "sends the subject as a plain message so the push notification has a preview" do
        expect(channel).to receive(:send_message).with(
          "reminder: hello",
          false,
          nil,
          nil,
          nil,
          nil,
          nil,
          0
        ).and_return(message)
        send_to
      end

      context "when silent" do
        subject(:send_to) { described_class.send_to(channel, rendered, subject: "reminder: hello", silent: true) }

        it "creates the plain message without a notification" do
          expect(channel).to receive(:send_message).with(
            "reminder: hello",
            false,
            nil,
            nil,
            nil,
            nil,
            nil,
            described_class::SUPPRESS_NOTIFICATIONS
          ).and_return(message)
          send_to
        end
      end

      it "converts the message to components v2 with the content nulled out and mention re-parsing suppressed" do
        expect(Discordrb::API::Channel).to receive(:edit_message).with(
          "Bot tok",
          20,
          30,
          nil,
          {parse: [], users: []},
          nil,
          rendered[:components],
          rendered[:flags]
        )
        send_to
      end

      it "returns the sent message" do
        expect(send_to).to eq(message)
      end

      context "with allowed user mentions" do
        subject(:send_to) do
          described_class.send_to(
            channel,
            rendered,
            subject: "reminder: hello",
            allowed_mentions: {parse: [], users: [77], roles: [88]}
          )
        end

        it "carries the users into the conversion so the mention resolves, without re-pinging roles" do
          expect(Discordrb::API::Channel).to receive(:edit_message).with(
            "Bot tok",
            20,
            30,
            nil,
            {parse: [], users: [77]},
            nil,
            rendered[:components],
            rendered[:flags]
          )
          send_to
        end
      end

      context "when the conversion fails" do
        before do
          allow(Discordrb::API::Channel).to receive(:edit_message).and_raise("500 oops")
        end

        it "leaves the plain message standing and returns it" do
          expect(send_to).to eq(message)
        end
      end
    end
  end

  describe ".button" do
    subject(:button) do
      described_class.button(
        custom_id: "mod:dismiss:abc",
        label: "Dismiss",
        style: described_class::BUTTON_DANGER
      )
    end

    it "builds a button block carrying the style, label, and custom_id" do
      expect(button).to eq(
        type: described_class::BUTTON,
        style: described_class::BUTTON_DANGER,
        label: "Dismiss",
        custom_id: "mod:dismiss:abc"
      )
    end

    context "without an explicit style" do
      subject(:button) { described_class.button(custom_id: "mod:confirm:abc", label: "Confirm scam") }

      it "defaults to the primary style" do
        expect(button[:style]).to eq(described_class::BUTTON_PRIMARY)
      end
    end
  end

  describe ".link_button" do
    subject(:link_button) { described_class.link_button(url: "https://example.test", label: "Example") }

    it "builds a link-style button carrying the url and label" do
      expect(link_button).to eq(
        type: described_class::BUTTON,
        style: described_class::BUTTON_LINK,
        url: "https://example.test",
        label: "Example"
      )
    end
  end

  describe ".container" do
    subject(:container) { described_class.container([described_class.text("hello")]) }

    it "wraps the blocks in a single accented container" do
      expect(container[:components].sole).to include(type: described_class::CONTAINER)
    end

    context "with a lead" do
      subject(:container) { described_class.container([described_class.text("hello")], lead: "<@&1> Patch day") }

      it "puts the lead text before the container" do
        expect(container[:components].map { |component| component[:type] }).to eq([described_class::TEXT_DISPLAY, described_class::CONTAINER])
        expect(container[:components].first[:content]).to eq("<@&1> Patch day")
      end
    end

    context "with buttons" do
      subject(:container) { described_class.container([described_class.text("hello")], buttons: [button]) }

      let(:button) { described_class.link_button(url: "https://example.test", label: "Example") }

      it "appends an action row after the container" do
        expect(container[:components].last).to eq(
          type: described_class::ACTION_ROW,
          components: [button]
        )
      end
    end
  end

  describe ".section" do
    subject(:section) { described_class.section([text], accessory: thumbnail) }

    let(:text) { described_class.text("hello") }
    let(:thumbnail) { described_class.thumbnail("https://example.test/icon.png") }

    it "wraps the blocks in a section carrying the accessory" do
      expect(section).to eq(
        type: described_class::SECTION,
        components: [text],
        accessory: thumbnail
      )
    end
  end

  describe ".thumbnail" do
    subject(:thumbnail) { described_class.thumbnail("https://example.test/icon.png") }

    it "builds a thumbnail block pointing at the url" do
      expect(thumbnail).to eq(
        type: described_class::THUMBNAIL,
        media: {url: "https://example.test/icon.png"}
      )
    end
  end
end

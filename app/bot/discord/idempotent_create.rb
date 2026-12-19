# frozen_string_literal: true

module Bot
  module Discord
    module IdempotentCreate
      ATTEMPTS = 3
      BACKOFF_SECONDS = 2

      module_function

      def call
        nonce = SecureRandom.hex(12)
        attempt = 1
        begin
          yield nonce
        rescue => e
          raise unless attempt < ATTEMPTS && discord_unavailable?(e)

          sleep(BACKOFF_SECONDS * attempt)
          attempt += 1
          retry
        end
      end

      def discord_unavailable?(error)
        while error
          return true if transient?(error)

          error = error.cause
        end
        false
      end

      def transient?(error)
        return error.http_code.to_i >= 500 if error.is_a?(RestClient::Exception)

        ::Integrations::Http::TRANSPORT_ERRORS.any? { error.is_a?(it) }
      end
      private_class_method :discord_unavailable?, :transient?
    end
  end
end

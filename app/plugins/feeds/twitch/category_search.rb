# frozen_string_literal: true

module Feeds
  class Twitch
    module CategorySearch
      MAX_QUERY = 100
      SHOWN = 20
      LEADING_ARTICLE = /\A(the|a|an)\s+/i

      def self.call(query)
        term = query.squish.first(MAX_QUERY)
        return [] if term.empty?

        found = CachedFetch.call(["feeds/twitch/category_search/v2", term.downcase], missing: "Twitch category search", failure_ttl: nil) do
          Integrations::Twitch::Categories.new.search(term).map { |game| {"id" => game.id, "name" => game.name} }
        end
        found && closest_first(found, term).first(SHOWN)
      end

      def self.closest_first(categories, term)
        categories.each_with_index.sort_by { |category, index| [closeness(category["name"], term), index] }.map(&:first)
      end
      private_class_method :closest_first

      def self.closeness(name, term)
        return 0 if squash(name) == squash(term)
        return 1 if squash(name.sub(LEADING_ARTICLE, "")) == squash(term)
        return 2 if squash(name).start_with?(squash(term))
        return 3 if name.downcase.split(/[^[:alnum:]]+/).any? { |word| word.start_with?(term.downcase) }

        4
      end
      private_class_method :closeness

      def self.squash(text)
        text.downcase.gsub(/[^[:alnum:]]/, "")
      end
      private_class_method :squash
    end
  end
end

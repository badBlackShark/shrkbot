# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::SiteFooter do
  include_context "component view context"

  subject(:html) { described_class.new.render_in(view_context) }

  let(:links) { Nokogiri::HTML5.fragment(html).css("nav a").to_h { |link| [link.text, link["href"]] } }

  it "links the source repository and the legal pages in one row" do
    expect(links).to eq(
      "Free and open source" => ReleaseInfo::REPO_URL,
      "Privacy policy" => "/privacy",
      "Terms of service" => "/terms",
      "Imprint" => "/imprint"
    )
  end
end

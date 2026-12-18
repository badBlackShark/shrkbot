# frozen_string_literal: true

class Components::SiteFooter < Components::Base
  def view_template
    footer(class: "border-t border-border-default px-6 py-8 text-xs text-text-muted") do
      nav(class: "flex flex-wrap items-center justify-center gap-x-4 gap-y-2") do
        footer_link(ReleaseInfo::REPO_URL, t(".source"))
        footer_link(privacy_policy_path, t(".privacy"))
        footer_link(terms_of_service_path, t(".terms"))
        footer_link(imprint_path, t(".imprint"))
      end
    end
  end

  private

  def footer_link(href, label)
    a(href:, class: "underline transition-colors hover:text-text-secondary") { label }
  end
end

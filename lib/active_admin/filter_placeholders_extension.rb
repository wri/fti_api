# frozen_string_literal: true

module ActiveAdmin
  # Empty filter dropdowns read "Any"; select2 takes data-placeholder over activeadmin_addons' empty placeholder option
  module FilterPlaceholdersExtension
    def input_html_options
      opts = super
      opts["data-placeholder"] ||= I18n.t("active_admin.any") if %w[select boolean].include?(as.to_s)
      opts
    end
  end
end

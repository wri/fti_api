# frozen_string_literal: true

module ActiveAdmin
  # The classic design (AdminDesignHelper) gets its own header and asset bundles: active_admin_classic.css/js
  module AdminDesignExtension
    def header(*args)
      helpers.admin_design_classic? ? insert_tag(ClassicAdminHeader, *args) : super
    end

    def stylesheet_link_tag(*sources, **options)
      helpers.stylesheet_link_tag(*sources.map { design_asset(it) }, **options)
    end

    def javascript_include_tag(*sources, **options)
      helpers.javascript_include_tag(*sources.map { design_asset(it) }, **options)
    end

    private

    def design_asset(source)
      return source unless helpers.admin_design_classic?

      source.to_s.sub(/\Aactive_admin(?=\.|\z)/, "active_admin_classic")
    end
  end
end

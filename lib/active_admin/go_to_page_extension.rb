# frozen_string_literal: true

module ActiveAdmin
  # Adds a "Go to page" field after the index pagination links (go_to_page.js)
  module GoToPageExtension
    protected

    def build_pagination
      super
      # countless pagination doesn't know the last page
      return unless @display_total && collection.total_pages > 1

      label class: "pagination_go_to_page" do
        text_node I18n.t("active_admin.pagination.go_to_page")
        input type: "number",
          min: 1,
          max: collection.total_pages,
          placeholder: collection.current_page,
          "data-param": @param_name || Kaminari.config.param_name
      end
    end
  end
end

module ActiveAdmin
  module PaperTrail
    module ShowPageExtension
      def main_content
        return version_error_message if params[:version] && resource.paper_trail.live?

        super
      end

      def version_error_message
        panel I18n.t("active_admin.versionate.error") do
          I18n.t("active_admin.versionate.display_error")
        end
      end
    end
  end
end

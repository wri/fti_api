module ActiveAdmin
  module PaperTrail
    module ShowPageExtension
      def main_content
        return version_error_message if params[:version] && helpers.try(:version_preview_failed?)

        super
      end

      def version_error_message
        panel "Error" do
          "There is a problem with displaying this version."
        end
      end
    end
  end
end

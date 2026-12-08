# frozen_string_literal: true

module Versionable
  def self.extended(base)
    base.instance_eval do
      sidebar :version_info, partial: "version_sidebar", only: :show

      controller do
        helper_method :versions, :version_preview_failed?

        def versions
          @versions
        end

        def version_preview_failed?
          @version_preview_failed
        end

        def show
          current = find_current_record
          @versions = CombinedVersion.build_for(current)
          resource = (version_preview(current) if params[:version]) || current
          # not sure why sometimes id is nil after reify
          resource.id = current.id if resource.id.nil?
          instance_variable_set("@#{resource_instance_name}", resource)
          show! # it seems to need this
        end

        private

        # The record right after version params[:version]; nil, flagged for the show page, when that cannot be shown.
        def version_preview(current)
          preview = @versions[params[:version].to_i]&.next&.reify(current)
          @version_preview_failed = preview.nil?
          preview
        rescue => e
          Sentry.capture_exception e
          raise if Rails.env.local?

          @version_preview_failed = true
          nil
        end

        def find_current_record
          model = resource.class.base_class
          if model.respond_to?(:with_deleted)
            model.includes(versions: :item).with_deleted.find(params[:id])
          else
            model.includes(versions: :item).find(params[:id])
          end
        end
      end

      member_action :version_history do
        current = find_current_record
        versions = CombinedVersion.build_for(current)
        render partial: "version_history",
          locals: {versions: versions, resource: current},
          layout: false
      end
    end
  end
end

# frozen_string_literal: true

module ActiveAdmin
  # Renders flash messages with a close button for the toasts (see app/views/active_admin/_flash_messages.html.erb)
  module FlashToastsExtension
    def build_flash_messages
      text_node helpers.render("active_admin/flash_messages", flash_messages: flash_messages)
    end
  end
end

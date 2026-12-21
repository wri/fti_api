# frozen_string_literal: true

module WarningsSilencer
  # gdal's SWIG bindings warn on load
  IGNORED = ["undefining the allocator of T_DATA class"].freeze

  def warn(message, ...)
    super unless IGNORED.any? { |ignored| message.include?(ignored) }
  end
end

Warning.extend(WarningsSilencer)

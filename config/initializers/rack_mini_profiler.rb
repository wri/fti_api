# frozen_string_literal: true

if defined?(Rack::MiniProfiler)
  # Version 5 also records query cache hits; a backtrace for each of them slows down pages with many queries
  Rack::MiniProfiler.config.backtrace_threshold_ms = 1
end

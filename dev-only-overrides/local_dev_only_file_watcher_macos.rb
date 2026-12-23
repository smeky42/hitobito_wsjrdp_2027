# frozen_string_literal: true

# LOCAL DEV ONLY. Docker on macOS does not report changed files to the
# container. So Rails must look for changes itself on each request.

# Never boot with this file in production
raise "local_dev_only_file_watcher_macos present in production!" if Rails.env.production?

if Rails.env.development?
  Rails.application.config.file_watcher = ActiveSupport::FileUpdateChecker
  puts "[hitobito_wsjrdp_2027] local override: polling file watcher enabled"
end

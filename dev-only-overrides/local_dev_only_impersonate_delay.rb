# frozen_string_literal: true

# LOCAL DEV ONLY. Shortens the wait before you can press the impersonation
# button in the admin tab.

# Never boot with this file in production
raise "local_dev_only_impersonate_delay present in production!" if Rails.env.production?

LOCAL_DEV_ONLY_IMPERSONATE_DELAY_MS = 1000

if Rails.env.development?
  # The settings file is optional. It can set another time, 0 means no wait:
  #
  #   dev_only:
  #     impersonate_delay:
  #       milliseconds: 0
  #
  # Restart the app after a change.
  #
  # Do not use __dir__ for the path: it follows the symlink of this file.
  settings_path =
    HitobitoWsjrdp2027::Wagon.root.join("config", "dev_only_settings.local.yml")
  dev_only_settings =
    File.exist?(settings_path) ? (YAML.safe_load_file(settings_path) || {}) : {}
  configured_ms = dev_only_settings.dig("dev_only", "impersonate_delay", "milliseconds")

  # config.x keeps the value when Rails reloads the code
  Rails.application.config.x.wsjrdp_impersonate_delay_ms =
    configured_ms.nil? ? LOCAL_DEV_ONLY_IMPERSONATE_DELAY_MS : Integer(configured_ms)
end

# frozen_string_literal: true

# LOCAL DEV ONLY. Skips the login: without a signed-in person, the app uses a
# fixed person.

# Never boot with this file in production
raise "local_dev_only_login_bypass present in production!" if Rails.env.production?

if Rails.env.development?
  # The settings file is optional. It can set the id of another person:
  #
  #   dev_only:
  #     login_bypass:
  #       current_user_person_id: 42
  #
  # After a change, restart the app and sign out once. A signed-in person takes
  # precedence over this id, also after the end of an impersonation.
  #
  # Do not use __dir__ for the path: it follows the symlink of this file.
  settings_path =
    HitobitoWsjrdp2027::Wagon.root.join("config", "dev_only_settings.local.yml")
  dev_only_settings =
    File.exist?(settings_path) ? (YAML.safe_load_file(settings_path) || {}) : {}
  configured_id = dev_only_settings.dig("dev_only", "login_bypass", "current_user_person_id")
  WSJRDP_LOGIN_BYPASS_PERSON_ID = configured_id.nil? ? 1 : Integer(configured_id)

  Rails.application.config.to_prepare do
    # A login never expires
    Devise.remember_for = 200.years
    Devise.timeout_in = 200.years

    ApplicationController.class_eval do
      # Requests with a token use the normal login. So they have only the
      # rights of the token, as in production.
      def wsjrdp_token_request?
        request.authorization.to_s.start_with?("Bearer ") ||
          request.headers["X-Token"].present? ||
          params[:access_token].present? || params[:token].present?
      end

      def authenticate? = wsjrdp_token_request?

      # The signed-in person comes first, so that impersonation works
      def current_person
        @current_person ||= warden.user(:person) ||
          (wsjrdp_token_request? ? nil : Person.find(WSJRDP_LOGIN_BYPASS_PERSON_ID))
      end
    end
  end
end

# frozen_string_literal: true

require "chartkick"

module HitobitoWsjrdp2027
  class Wagon < Rails::Engine
    include Wagons::Wagon

    # Set the required application version.
    app_requirement ">= 0"

    # Add a load path for this specific wagon
    config.autoload_paths += %W[
      #{config.root}/app/abilities
      #{config.root}/app/domain
      #{config.root}/app/jobs
      #{config.root}/app/controllers
    ]

    config.to_prepare do
      # extend application classes here

      # Models
      # Role first: Group::Root's role classes use admin_only_assignment at
      # class-definition time, and including Wsjrdp2027::Group loads them. It
      # must also precede the permission registration below: that references
      # Role, which can pull the role classes in with it -- and they would then
      # be defined before admin_only_assignment exists.
      Role.include Wsjrdp2027::Role

      # Our categories of the Hitobito log, each a tab of its page:
      # documents for registering the registration uploads
      # (Wsjrdp2027::RegisterDocumentsJob), credentials for the credential
      # store (Wsjrdp::Credentials::LOG_CATEGORY).
      HitobitoLogEntry.categories |= %w[documents credentials]

      # Own permissions, extending the core's Role::Permissions (the
      # core keeps that constant mutable precisely to allow this). Our
      # finance access adds :finance_read, :finance_audit and
      # :finance_manage to the core's :finance; the contingent pages
      # have :contingent_read and :contingent_write.
      #
      # This MUST run before the ability concerns further down: AbilityDsl's
      # recorder rejects any permission missing from Role::Permissions
      # ("Unknown permission"), and the concerns register their rules on
      # `include`. It belongs in to_prepare rather than an initializer because
      # Role is autoloaded (and is reloaded in development, which resets the
      # constant) -- hence also the idempotence guard.
      %i[finance_read finance_audit finance_manage contingent_read contingent_write].each do |permission|
        Role::Permissions << permission unless Role::Permissions.include?(permission)
      end
      Role::PermissionImplications[:contingent_write] ||= :contingent_read
      # Marks the tier as write-granting. The core only defines this constant
      # and does not read it (yet); the entry keeps the semantics right should
      # it start to.
      %i[finance_manage contingent_write].each do |permission|
        Role::WRITING_PERMISSIONS << permission unless Role::WRITING_PERMISSIONS.include?(permission)
      end
      # AbilityDsl::UserContext only builds its group/layer lookup for the
      # permissions listed here (init_permission_groups / init_permission_layers),
      # and both constants are explicitly meant to be extended. Without this,
      # permission_layer_ids(:finance_read) would simply return nil and every
      # constraint built on it would fail. Both are layer-scoped, like :finance.
      %i[finance_read finance_audit finance_manage].each do |permission|
        unless AbilityDsl::UserContext::GROUP_PERMISSIONS.include?(permission)
          AbilityDsl::UserContext::GROUP_PERMISSIONS << permission
        end
        unless AbilityDsl::UserContext::LAYER_PERMISSIONS.include?(permission)
          AbilityDsl::UserContext::LAYER_PERMISSIONS << permission
        end
      end

      Group.include Wsjrdp2027::Group
      Person.include Wsjrdp2027::Person
      Person.include Wsjrdp2027::Person::JamboreeData
      Event.include Wsjrdp2027::Event
      AdditionalEmail.include Wsjrdp2027::AdditionalEmail
      ActsAsTaggableOn::Tagging.include Wsjrdp2027::ActsAsTaggableOn::Tagging
      ServiceToken.prepend Wsjrdp2027::ServiceToken
      Authenticatable::Tokens.prepend Wsjrdp2027::Authenticatable::Tokens
      FamilyMember.prepend Wsjrdp2027::FamilyMember
      PaperTrail::Version.prepend Wsjrdp2027::PaperTrail::Version
      HouseholdAsideMemberComponent.prepend Wsjrdp2027::HouseholdAsideMemberComponent

      # Concerns
      Contactable.prepend Wsjrdp2027::Concerns::Contactable

      # Controllers
      PeopleController.prepend Wsjrdp2027::PeopleController
      PeopleController.before_render_edit :load_rdp_groups
      # History, log and security tools at /people/:id/... too, in the
      # primary group.
      [Person::HistoryController, Person::LogController, Person::SecurityToolsController].each do |controller|
        controller.prepend Wsjrdp2027::Person::PageInPrimaryGroup
      end
      Person::SecurityToolsController.prepend Wsjrdp2027::Person::SecurityToolsController
      # group_person_path/_url of the primary group: the person's page at
      # /people/:id (the route below, Wsjrdp2027::GroupPersonPaths).
      Rails.application.routes.named_routes.path_helpers_module.prepend Wsjrdp2027::GroupPersonPaths::Path
      Rails.application.routes.named_routes.url_helpers_module.prepend Wsjrdp2027::GroupPersonPaths::Url
      GroupsController.prepend Wsjrdp2027::GroupsController
      Groups::SelfInscriptionController.include Wsjrdp2027::Groups::SelfInscriptionController
      Group::StatisticsController.include Wsjrdp2027::StatisticsController
      MailingListsController.include Wsjrdp2027::MailingListsController
      Person::QueryController.include Wsjrdp2027::Person::QueryController
      ServiceTokensController.prepend Wsjrdp2027::ServiceTokensController

      # Decorators
      PersonDecorator.prepend Wsjrdp2027::PersonDecorator
      ContactableDecorator.prepend Wsjrdp2027::ContactableDecorator
      PaperTrail::VersionDecorator.prepend Wsjrdp2027::PaperTrail::VersionDecorator
      ServiceTokenDecorator.prepend Wsjrdp2027::ServiceTokenDecorator

      # Helpers
      Sheet::Base.singleton_class.prepend Wsjrdp2027::Sheet::BaseClass
      Sheet::Base.prepend Wsjrdp2027::Sheet::Base
      Sheet::Person.include Wsjrdp2027::Sheet::Person
      Sheet::Group.include Wsjrdp2027::Sheet::Group
      NavigationHelper.include Wsjrdp2027::NavigationHelper
      FormatHelper.prepend Wsjrdp2027::FormatHelper
      SheetHelper.prepend Wsjrdp2027::SheetHelper
      WebpackHelper.prepend Wsjrdp2027::WebpackHelper
      StandardFormBuilder.prepend Wsjrdp2027::StandardFormBuilder

      # Abilities
      # The finance cap (Wsjrdp2027::FinanceCap): the session parameter on the
      # controller, the constructor argument on Ability, the subtraction in the
      # UserContext.
      ApplicationController.prepend Wsjrdp2027::Concerns::SessionSettings
      # Both controllers that authenticate (Authenticatable): the pages and
      # the JSON:API.
      ApplicationController.prepend Wsjrdp2027::Concerns::ActingPersonToken
      JsonApiController.prepend Wsjrdp2027::Concerns::ActingPersonToken
      Ability.prepend Wsjrdp2027::Ability
      AbilityDsl::UserContext.prepend Wsjrdp2027::UserContext
      EventAbility.include Wsjrdp2027::EventAbility
      GroupAbility.include Wsjrdp2027::GroupAbility
      PersonAbility.include Wsjrdp2027::PersonAbility
      VariousAbility.include Wsjrdp2027::VariousAbility
      MailingListAbility.include Wsjrdp2027::MailingListAbility
      SubscriptionAbility.include Wsjrdp2027::SubscriptionAbility
      RoleAbility.include Wsjrdp2027::RoleAbility
      ServiceTokenAbility.include Wsjrdp2027::ServiceTokenAbility
      TokenAbility.prepend Wsjrdp2027::TokenAbility

      # Other
      Wizards::Steps::NewUserForm.include Wsjrdp2027::Wizards::Steps::NewUserForm
      PersonSerializer.include Wsjrdp2027::PersonSerializer
      Event::ParticipationContactData.include Wsjrdp2027::Event::ParticipationContactData

      PaperTrail::Events::Base.include Wsjrdp2027::PaperTrail::Events::Base
      # Writes the decimals of selected attributes as plain strings
      # (Wsjrdp2027::PaperTrail::YamlSerializer).
      PaperTrail.serializer = Wsjrdp2027::PaperTrail::YamlSerializer

      ActiveSupport.on_load(:action_view) { include Chartkick::Helper }
    end

    # Role carries admin_only_assignment, and the group role classes use it at
    # CLASS-DEFINITION time (Group::Root::Admin, Group::Extern::FinanceAuditor,
    # ...). A to_prepare include is not enough: after a code reload a role class
    # can be autoloaded before to_prepare has re-included the concern, and the
    # class body then dies with
    #   NoMethodError: undefined method `admin_only_assignment='
    # (reproducible in development: touch any of those files, the FIRST request
    # afterwards fails, the second succeeds). Zeitwerk's on_load fires exactly
    # when Role is defined -- on every load, reloads included -- so the
    # attribute is guaranteed to exist before any subclass body runs.
    initializer "wsjrdp_2027.role_extensions" do |_app|
      Rails.autoloaders.main.on_load("Role") do |klass, _abspath|
        klass.include Wsjrdp2027::Role
      end
    end

    initializer "wsjrdp_2027.add_settings" do |_app|
      Settings.add_source!(File.join(paths["config"].existent, "settings.yml"))
      # Settings of one Rails environment only, e.g. the public HMAC secret of
      # development service tokens (Wsjrdp2027::ServiceTokenHmacKeys).
      environment_settings = root.join("config", "settings", "#{Rails.env}.yml")
      Settings.add_source!(environment_settings.to_s) if environment_settings.exist?
      Settings.reload!
    end

    # The environment Wsjrdp2027::ServiceTokenHmacKeys reads, taken at boot.
    # The keys are kept behind a lambda, so that inspecting the configuration
    # does not print them.
    initializer "wsjrdp_2027.service_token_hmac_keys" do |app|
      hmac_keys = ENV["HITOBITO_SERVICE_TOKEN_HMAC_KEYS"].dup.freeze
      app.config.x.service_token_hmac_keys = -> { hmac_keys }
      app.config.x.rails_stage = ENV["RAILS_STAGE"]
    end

    # Parses HITOBITO_SERVICE_TOKEN_HMAC_KEYS once, logs which keys are active
    # and accepted, and stops any stage but production on a bad entry.
    config.after_initialize do
      Wsjrdp2027::ServiceTokenHmacKeys.current
    end

    # A settings source, because development reloads the settings on every
    # request. Specs expect the plain name.
    config.after_initialize do
      next if Rails.env.test? || !Wsjrdp2027::StageMarker.marked?

      name = Wsjrdp2027::StageMarker.application_name(Settings.application.name)
      Settings.add_source!("application" => {"name" => name})
      Settings.reload!
    end

    # The credential store's environment, taken at boot: the keys, their
    # label, and the override variables (every other HITOBITO_CREDENTIAL*
    # variable). Keys and variables are kept behind lambdas, so that
    # inspecting the configuration does not print them.
    initializer "wsjrdp_2027.credential_environment" do |app|
      keys = ENV["HITOBITO_CREDENTIAL_KEYS"].dup.freeze
      variables = ENV.to_h.select { |name, _value| name.start_with?("HITOBITO_CREDENTIAL") }
        .except("HITOBITO_CREDENTIAL_KEYS", "HITOBITO_CREDENTIAL_LABEL").freeze
      app.config.x.credential_keys = -> { keys }
      app.config.x.credential_label = ENV["HITOBITO_CREDENTIAL_LABEL"]
      app.config.x.credential_variables = -> { variables }
    end

    # Reads the overrides, then the keys (which may come from the local
    # file), once; stops every stage but production on anything not
    # understood.
    config.after_initialize do
      Wsjrdp::Credentials::Overrides.current
      Wsjrdp::Credentials::Keys.current
    end

    # Keeps the value columns of wsjrdp_credentials out of the SQL log. The
    # core's filter_parameters come too late: ActiveRecord::Base is loaded
    # before config/initializers run.
    initializer "wsjrdp_2027.credential_log_filter" do
      ActiveSupport.on_load(:active_record) do
        self.filter_attributes += %w[secret_data public_data]
      end
    end

    # The person's page at /people/:id in the default group
    # (Person#default_group), handled by PeopleController
    # (Wsjrdp2027::PeopleController): show, and update and destroy -- the
    # forms and delete links of the core build their target with
    # group_person_path, which answers /people/:id in the primary group
    # (Wsjrdp2027::GroupPersonPaths). For HTML (Turbo's form submissions
    # included) and for a client that names no format it understands --
    # Accept */* or an unknown type, as curl and fetch send it -- which gets
    # the page as the group's URL gives it. A registered other format (json,
    # pdf, vcf) keeps the core's route, which redirects to the group's URL.
    # Prepended: the core's route of the same path (person/top#show) would
    # win otherwise. Only numeric ids, so /people/query and the like stay the
    # core's. In the core's locale scope, as LanguageRouteScope has it
    # (without its own route /:locale, which the core draws).
    initializer "wsjrdp_2027.person_page_route" do |app|
      app.routes.prepend do
        page = lambda do |request|
          format = request.format
          request.path_parameters[:id].to_s.match?(/\A\d+\z/) &&
            (format.nil? || format.symbol.nil? || format.html?)
        end
        routes = lambda do
          get "/people/:id" => "people#show", :format => false, :constraints => page
          match "/people/:id" => "people#update", :via => [:patch, :put], :format => false, :constraints => page
          delete "/people/:id" => "people#destroy", :format => false, :constraints => page
        end
        languages = Settings.application.languages.to_hash.keys
        if languages.size > 1
          scope "(:locale)", locale: /#{languages.join("|")}/, &routes
        else
          routes.call
        end
      end
    end

    initializer "wsjrdp_2027.add_inflections" do |_app|
      ActiveSupport::Inflector.inflections do |inflect|
        # inflect.irregular 'census', 'censuses'
      end
    end

    initializer "wsjrdp_2027.assets.precompile" do |app|
      app.config.assets.precompile += %w[
        hitobito_wsjrdp_2027/application.js
        hitobito_wsjrdp_2027/turbo_stream_actions.js
        hitobito_wsjrdp_2027/jamboree_data_form.js
        hitobito_wsjrdp_2027/primary_role_dialog.js
      ]
    end

    private

    def seed_fixtures
      fixtures = root.join("db", "seeds")
      ENV["NO_ENV"] ? [fixtures] : [fixtures, File.join(fixtures, Rails.env)]
    end
  end
end

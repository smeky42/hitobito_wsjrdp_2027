# frozen_string_literal: true

module Wsjrdp2027::PersonAbility
  extend ActiveSupport::Concern

  included do
    include Wsjrdp2027::FinanceAccess

    on(Person) do
      # Replaced original permission:
      # permission(:any).may(:show, :update, :update_email, :primary_group, :totp_reset, :security)
      #   .herself
      permission(:any)
        .may(:primary_group, :totp_reset, :security)
        .nobody
      permission(:any)
        .may(:show, :update, :update_email)
        .herself

      # Replaced original permission:
      # permission(:any)
      #   .may(:show_details, :show_full, :history, :log, :index_invoices, :update_settings)
      #   .herself_unless_only_basic_permissions_roles
      permission(:any)
        .may(:history, :log, :index_invoices, :update_settings)
        .nobody
      permission(:any)
        .may(:show_details, :show_full)
        .herself_unless_only_basic_permissions_roles

      # permission(:group_full).may(:show_full, :history).in_same_group
      # permission(:group_full)
      #   .may(:update, :primary_group, :send_password_instructions, :log, :index_tags, :manage_tags,
      #     :security)
      #   .non_restricted_in_same_group
      # permission(:group_full).may(:update_email).if_permissions_in_all_capable_groups
      # permission(:group_full).may(:create).all # restrictions are on Roles
      permission(:group_full)
        .may(:log, :history, :security, :update_email, :update_settings, :create, :index_tags,
          :manage_tags, :primary_group).nobody
      permission(:group_full).may(:show_full).in_same_group
      # Family links (FamilyMember): whoever has the privileged view of the
      # person -- the core's :log rules, with the same permissions and
      # conditions (keep them in step) -- and the unit leaders of the
      # person's unit (:group_full in the same group).
      permission(:group_and_below_full).may(:update_family).non_restricted_in_same_group_or_below
      permission(:layer_full).may(:update_family).non_restricted_in_same_layer
      permission(:layer_and_below_full).may(:update_family).non_restricted_in_same_layer_or_visible_below
      permission(:group_full).may(:update_family).in_same_group
      # The deregistration page: the core's :log rules without :group_full
      # (keep them in step).
      permission(:group_and_below_full).may(:show_deregistration, :update_deregistration)
        .non_restricted_in_same_group_or_below
      permission(:layer_full).may(:show_deregistration, :update_deregistration).non_restricted_in_same_layer
      permission(:layer_and_below_full).may(:show_deregistration, :update_deregistration)
        .non_restricted_in_same_layer_or_visible_below
      # permission(:group_full)
      #   .may(:update, :primary_group)
      #   .non_restricted_in_same_group
      # permission(:group_full).may(:update_email).if_permissions_in_all_capable_groups
      # permission(:group_full).may(:create).all # restrictions are on Roles

      # The person's Beitrag page, read-only (Person::FeeController): from the
      # audit tier up, which sees the people's fee data in the finance lists
      # already. Nothing else on the person -- no :show, no :log, no other
      # page.
      permission(:finance_audit).may(:show_finance).if_finance_audit
      permission(:finance).may(:update_finance).if_finance_write
      permission(:finance_manage).may(:admin_finance, :update_finance, :destroy_finance).if_finance_manage
      permission(:admin).may(:update_finance).all

      permission(:admin).may(:update_wsjrdp_email, :update_moss_email).all
      permission(:admin).may(:show_keycloak_username, :update_keycloak_username).all
      # The page Einstellungen > Ländercodes (CountryCodesController).
      class_side(:country_codes).if_admin
      # The page Einstellungen > Hintergrund-Jobs (BackgroundJobsController).
      class_side(:background_jobs).if_admin
    end
  end
end

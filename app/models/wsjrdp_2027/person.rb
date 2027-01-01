# frozen_string_literal: true

require "iban-tools"
require "geocoder"

module Wsjrdp2027::Person
  include ContractHelper
  include WsjrdpInstallmentsHelper

  # This is just local to this module, it doesn't override anything when this module in included
  GENDERS = %w[m w d].freeze
  BUDDY_ID_FORMAT = /^(?<tag>[a-zA-Z0-9_äöüÄÖÜß]+-[a-zA-Z0-9_äöüÄÖÜß]+)-(?<id>\d+)$/

  # Who ended the participation: the person themselves ("Abmeldung") or the
  # contingent ("Kündigung"), or the registration was cancelled. The kind
  # belongs to the person's deregistration row (WsjrdpDeregistration); the name
  # stays here for everyone who asks the person for it.
  DEREGISTRATION_KINDS = WsjrdpDeregistration::KINDS

  # The accessors stored in a column of the row, by the person's name.
  DEREGISTRATION_COLUMN_ATTRS = {
    deregistration_issue: :issue,
    deregistration_requested_date: :requested_date,
    deregistration_effective_date: :effective_date,
    deregistration_kind: :kind,
    deregistration_reply_due_date: :reply_due_date,
    deregistration_form_show_contractual_compensation: :show_contractual_compensation
  }.freeze
  # The accessors stored in form_snapshot, by the person's name.
  DEREGISTRATION_SNAPSHOT_ATTRS = {
    deregistration_form_created_date: "created_date",
    deregistration_effective_reply_due_date: "effective_reply_due_date",
    deregistration_refund_account_holder: "refund_account_holder",
    deregistration_refund_iban: "refund_iban",
    deregistration_refund_bic: "refund_bic",
    deregistration_refund_sepa_address: "refund_sepa_address",
    deregistration_person_role: "person_role",
    deregistration_person_role_name: "person_role_name",
    deregistration_person_team_unit: "person_team_unit"
  }.freeze
  # The accessors stored in additional_info["refund_receipt"].
  DEREGISTRATION_RECEIPT_ATTRS = {
    deregistration_receipt_created_date: "created_date",
    deregistration_receipt_created_by_id: "created_by_id",
    deregistration_receipt_snapshot: "snapshot",
    deregistration_refund_receipt_text: "text",
    deregistration_refund_receipt_show_default_explanation: "show_default_explanation"
  }.freeze
  DEREGISTRATION_DATE_ATTRS = %i[
    deregistration_requested_date deregistration_effective_date deregistration_reply_due_date
    deregistration_form_created_date deregistration_effective_reply_due_date
    deregistration_receipt_created_date
  ].freeze

  # The jamboree role (wsj_role) a contingent role (wsjrdp_role) goes with:
  # the same name, except BMT, who are IST on the jamboree. A person whose
  # jamboree role is another one (#role_difference) is not wrong -- a CMT
  # member can serve as JPT -- but it is worth seeing.
  WSJRDP_ROLE_TO_NATURAL_WSJ_ROLE = {"BMT" => "IST"}.freeze

  # The contingent roles, short, by the end of the payment role's type
  # (#short_payment_role). The rules of a document kind name these
  # (WsjrdpDocumentKind#role_rules).
  SHORT_PAYMENT_ROLES = {
    "Unit::Member" => "YP",
    "Unit::Leader" => "UL",
    "Ist::Member" => "IST",
    "Root::Member" => "CMT",
    "Extern::Member" => "EXT"
  }.freeze

  # The role types finance_group_ids is effective for: it counts only for
  # holders of :layer_and_below_full, and these three are the roles that carry
  # it outside a person's own layer (doc/roles.md -> "Finance on a group's
  # page"). The Verwaltung page offers exactly these people for a new entry.
  FINANCE_GROUP_CANDIDATE_ROLE_TYPES = %w[
    Group::Root::Leader
    Group::Unit::Manager
    Group::Ist::Leader
  ].freeze

  # Note: Do not include store_accessor attributes in FILTER_ATTRS
  WSJRDP_FILTER_ATTRS = [
    :status,
    :early_payer,
    :foto_permission,
    :diet, :medical_eating_disorders,
    :rdp_association, :rdp_association_region, :rdp_association_sub_region,
    :rdp_association_group,
    :unit_code
  ].freeze

  # Note: Do not include store_accessor attributes in PUBLIC_ATTRS
  WSJRDP_PUBLIC_ATTRS = WSJRDP_FILTER_ATTRS + [
    :additional_info,
    :zero_padded_id
  ].freeze

  # internal attrs are not paper trailed
  WSJRDP_INTERNAL_ATTRS = [
    :additional_info,  # note: Also in WSJRDP_PUBLIC_ATTRS
    :wsjrdp_user_preferences,  # internal only, NOT public
    :cluster_code,  # note: Also in WSJRDP_PUBLIC_ATTRS
    :moss_email_created_at,
    :moss_email_updated_at,
    :planned_total_fee_reduction,
    :planned_total_fee_reduction_issue,
    :planned_total_fee_reduction_hint,
    :planned_total_fee_reduction_comment,
    :wsjrdp_email_created_at,
    :wsjrdp_total_fee_reduction_comment,  # finance only, kept out of the person log
    :wsjrdp_installments_comment,  # finance only, kept out of the person log
    :wsjrdp_regular_full_fee,  # generated from payment_role and the override, which are logged
    :wsjrdp_total_fee,  # generated from the columns above and the reductions, which are logged
    :wsjrdp_email_updated_at,
    :zero_padded_id  # note: Also in WSJRDP_PUBLIC_ATTRS
  ].freeze

  # Added to INTERNAL_ATTRS and used_attributes, but not skipped from paper trail
  WSJRDP_INTERNAL_ATTRS_WITH_PAPER_TRAIL = [
    :company_name,
    :company
  ]

  WSJRDP_SEARCHABLE_ATTRS = [
    :id,
    :additional_contact_name_a, :additional_contact_adress_a, :additional_contact_email_a, :additional_contact_phone_a,
    :additional_contact_name_b, :additional_contact_adress_b, :additional_contact_email_b, :additional_contact_phone_b,
    :sepa_name, :sepa_address, :sepa_mail, :sepa_iban
    # :zero_padded_id - can not be included as it is a generated column
  ].freeze

  # The role types with a fee and the respective payment role type.
  WSJRDP_ROLE_TYPE_TO_PAYMENT_ROLE_TYPE_MAP = {
    "Group::Extern::Member" => "Group::Extern::Member",
    "Group::Extern::FinanceAccountant" => "Group::Extern::Member",
    "Group::Extern::FinanceAuditor" => "Group::Extern::Member",
    "Group::Ist::Leader" => "Group::Ist::Member",
    "Group::Ist::Member" => "Group::Ist::Member",
    "Group::Root::HeadOfContingent" => "Group::Root::Member",
    "Group::Root::ExtendedHeadOfContingent" => "Group::Root::Member",
    "Group::Root::Leader" => "Group::Root::Member",
    "Group::Root::Member" => "Group::Root::Member",
    "Group::Unit::Leader" => "Group::Unit::Leader",
    "Group::Unit::Member" => "Group::Unit::Member",
    "Group::Unit::UnapprovedLeader" => "Group::Unit::Leader"
  }.freeze

  # What the generated fee columns (wsjrdp_regular_full_fee, wsjrdp_total_fee)
  # are computed from. A save that changes one of them leaves the loaded
  # columns behind the database (#refresh_fee_columns).
  WSJRDP_FEE_INPUT_ATTRS = %w[
    payment_role status wsjrdp_total_fee_reduction
    wsjrdp_regular_full_fee_override wsjrdp_extra_total_fee_reduction wsjrdp_total_fee_override
  ].freeze

  # The participation contract (contract_status): none until the first
  # confirmation, confirmed while in force, ended by a deregistration after
  # one. replacement_pending: a change of the payment role type needs a new
  # contract; the old one is still in force by law until the new one is
  # confirmed, but nothing is collected meanwhile. Apart from status, which
  # follows the documents and may step back.
  CONTRACT_STATUSES = %w[none confirmed replacement_pending ended].freeze
  # A contract in force: confirmed, or waiting for its replacement (the old
  # one holds until then).
  CONTRACT_IN_FORCE = %w[confirmed replacement_pending].freeze

  # The wsjrdp_role values asked to order a uniform (uniform_order_available?).
  UNIFORM_ORDER_WSJRDP_ROLES = %w[CMT UL IST BMT].freeze

  WSJRDP_ROLE_TYPE_TO_WSJ_ROLE_MAP = {
    "Group::Extern::Member" => "EXT",
    "Group::Extern::FinanceAccountant" => "EXT",
    "Group::Extern::FinanceAuditor" => "EXT",
    "Group::Ist::Leader" => "IST",
    "Group::Ist::Member" => "IST",
    "Group::Root::HeadOfContingent" => "CMT",
    "Group::Root::ExtendedHeadOfContingent" => "CMT",
    "Group::Root::Leader" => "CMT",
    "Group::Root::Member" => "CMT",
    "Group::Unit::Leader" => "UL",
    "Group::Unit::Member" => "YP",
    "Group::Unit::UnapprovedLeader" => "UL"
  }.freeze

  def self.included(base)
    # Be careful to modify existing variables instead of re-assigning
    # them to avoid Ruby warnings.
    Person::FILTER_ATTRS.concat(WSJRDP_FILTER_ATTRS)
    Person::FILTER_ATTRS.delete :company_name
    Person::PUBLIC_ATTRS.concat(WSJRDP_PUBLIC_ATTRS)
    Person::INTERNAL_ATTRS.concat(WSJRDP_INTERNAL_ATTRS)
    Person::INTERNAL_ATTRS.concat(WSJRDP_INTERNAL_ATTRS_WITH_PAPER_TRAIL)
    Person.used_attributes.concat(WSJRDP_PUBLIC_ATTRS)
    Person.used_attributes.concat(WSJRDP_INTERNAL_ATTRS)
    Person.used_attributes.concat(WSJRDP_INTERNAL_ATTRS_WITH_PAPER_TRAIL)
    Person.used_attributes.uniq!
    # Searching for birthdays interferes too much with searching for a
    # persons id, so we remove :birthday from SEARCHABLE_ATTRS.
    Person::SEARCHABLE_ATTRS.delete :birthday
    Person::SEARCHABLE_ATTRS.concat(WSJRDP_SEARCHABLE_ATTRS)
    base.paper_trail_options[:skip].concat(WSJRDP_INTERNAL_ATTRS.map(&:to_s))

    base.extend Geocoder::Model::Base

    # This hack is needed to make Person::GENDERS return the right value
    base.send(:remove_const, :GENDERS) if base.const_defined?(:GENDERS)
    base.const_set(:GENDERS, GENDERS)

    base.class_eval do
      include WsjrdpJsonbHelper
      include WsjrdpNumberHelper
      include WsjrdpSchemaValidationHelper

      # Remove the core's inclusion validator (just two genders) so we can
      # re-declare it with three below.
      remove_schema_validations :gender, only: :inclusion

      # Then add the attr with validator and the setter again
      i18n_enum :gender, GENDERS
      i18n_setter :gender, (GENDERS + [nil])

      validate :validate_iban_format
      validate :validate_buddy_id_ul, if: :buddy_id_ul_changed?
      validate :validate_buddy_id_yp, if: :buddy_id_yp_changed?

      has_many :accounting_entries, -> { order(:created_at, :id) }, inverse_of: :subject, dependent: :destroy
      has_many :direct_debit_pre_notifications, -> { order(:created_at, :id) }, inverse_of: :subject, class_name: "WsjrdpDirectDebitPreNotification", dependent: :destroy
      has_many :managed_cost_center_items, -> { cost_centers }, inverse_of: :manager, class_name: "MossDimensionItem", foreign_key: :manager_person_id, dependent: :nullify
      has_many :managed_cost_centers, -> { order(:number, :id) }, through: :managed_cost_center_items, source: :cost_center
      has_many :personal_accounts, -> { order(:number, :id) }, inverse_of: :represented_person, class_name: "WsjrdpPersonalAccount", foreign_key: :represented_person_id, dependent: :nullify
      # The Moss subject moved to the BOOKING level with the unification and is
      # now the CONTRIBUTION subject (whose Beitrag a booking concerns).
      # as: sets the *_type filter too, so this only ever returns Person rows.
      has_many :moss_bookings, -> { order(:id) },
        as: :contribution_subject, inverse_of: :contribution_subject, dependent: :nullify
      # Mostly one; a few people have several Moss users.
      has_many :moss_users, -> { order(:id) }, inverse_of: :person, dependent: :nullify

      # Overwrite addition_emails to establish a default ordering
      has_many :additional_emails, -> { order(:position, :id) }, as: :contactable, inverse_of: :contactable, dependent: :destroy

      # No dependent: the documents outlive the person and keep pointing at it.
      # Deleting the person deletes them softly instead
      # (#soft_delete_wsjrdp_documents).
      has_many :wsjrdp_documents, as: :subject, inverse_of: :subject # rubocop:disable Rails/HasManyOrHasOneDependent

      # Who confirmed the contract in force: a Person (the script's
      # Administrator included) or a ServiceToken.
      belongs_to :contract_confirmed_by, polymorphic: true, optional: true
      validates :contract_status, inclusion: {in: CONTRACT_STATUSES}
      before_destroy :soft_delete_wsjrdp_documents

      before_save :maybe_update_payment_or_wsj_role
      before_save :geocode_full_address, if: :address_changed?
      before_save :tag_good_conduct_missing, if: :status_changed?
      before_save :track_contract, if: :status_changed?
      after_save :_save_planned_fee_rule, if: :planned_fee_rule_changed?
      after_save :refresh_fee_columns, if: -> { saved_changes.keys.intersect?(WSJRDP_FEE_INPUT_ATTRS) }

      jsonb_accessor :additional_info, :sepa_mandate_id, strip: true
      attribute :sepa_mandate_id, :string

      jsonb_accessor :additional_info, :debit_return_issue, strip: true
      attribute :debit_return_issue, :string

      jsonb_accessor :additional_info, :wsjrdp_email, strip: true, created_at_key: :wsjrdp_email_created_at, updated_at_key: :wsjrdp_email_updated_at
      jsonb_accessor :additional_info, :wsjrdp_email_created_at
      jsonb_accessor :additional_info, :wsjrdp_email_updated_at
      jsonb_accessor :additional_info, :wsjrdp_email_goto
      jsonb_accessor :additional_info, :wsjrdp_email_is_mailbox
      attribute :wsjrdp_email, :string
      attribute :wsjrdp_email_created_at, :datetime
      attribute :wsjrdp_email_updated_at, :datetime
      # attribute :wsjrdp_email_goto, :array
      attribute :wsjrdp_email_is_mailbox, :boolean

      jsonb_accessor :additional_info, :moss_email, strip: true, created_at_key: :moss_email_created_at, updated_at_key: :moss_email_updated_at
      jsonb_accessor :additional_info, :moss_email_created_at
      jsonb_accessor :additional_info, :moss_email_updated_at
      jsonb_accessor :additional_info, :moss_email_goto
      jsonb_accessor :additional_info, :moss_invited_at
      jsonb_accessor :additional_info, :moss_phone
      jsonb_accessor :additional_info, :moss_role
      jsonb_accessor :additional_info, :moss_status
      jsonb_accessor :additional_info, :moss_team
      jsonb_accessor :additional_info, :moss_access_without_contract, cast: :boolean
      jsonb_accessor :additional_info, :moss_user_not_needed, cast: :boolean
      attribute :moss_email, :string
      attribute :moss_email_created_at, :datetime
      attribute :moss_email_updated_at, :datetime
      # attribute :moss_email_goto, :array
      attribute :moss_invited_at, :datetime
      attribute :moss_phone, :string
      attribute :moss_role, :string
      attribute :moss_status, :string
      attribute :moss_team, :string

      jsonb_accessor :additional_info, :keycloak_username, strip: true
      attribute :keycloak_username, :string

      # The person's deregistrations (WsjrdpDeregistration), one row per
      # version; the deregistration_* accessors further down work on the
      # current one (#deregistration) and the person's save saves it. The
      # data lived in additional_info before (migration 20261115000100); old
      # entries of the person log still show its changes
      # (Wsjrdp2027::PaperTrail::VersionDecorator#deregistration_record_change).
      has_many :wsjrdp_deregistrations, -> { order(:number) }, class_name: "WsjrdpDeregistration",
        foreign_key: :person_id, inverse_of: :person, autosave: true, dependent: nil
      # Blank is the default, not an error: an absent kind reads as a withdrawal
      # (#deregistration_kind_or_default).
      validates :deregistration_kind, inclusion: {in: DEREGISTRATION_KINDS}, allow_blank: true
      # A value a deregistration writer could not read (a date, an amount):
      # the writer leaves the stored value and notes the field; validation
      # names it, so the save fails with the field's error (errors added in
      # a writer would be cleared by valid?).
      validate :validate_deregistration_input

      jsonb_accessor :additional_info, :late_confirmation_issue, strip: true
      attribute :late_confirmation_issue, :string

      jsonb_accessor :additional_info, :short_last_name, strip: true
      attribute :short_last_name, :string

      jsonb_accessor :additional_info, :is_preallocated_ist
      attribute :is_preallocated_ist, :boolean

      jsonb_accessor :additional_info, :raw_wsjrdp_role
      attribute :raw_wsjrdp_role, :string

      eur_attribute :total_fee_eur, cents_attr: :total_fee_cents
      eur_attribute :amount_paid_eur, cents_attr: :amount_paid_cents
      # Its writer is replaced further down (#deregistration_actual_compensation_eur=).
      eur_attribute :deregistration_actual_compensation_eur, cents_attr: :deregistration_actual_compensation_cents

      jsonb_accessor :additional_info, :planned_total_fee_reduction, strip: true
      attribute :planned_total_fee_reduction, :decimal
      cents_attribute :planned_total_fee_reduction, eur_attr: :planned_total_fee_reduction

      jsonb_accessor :additional_info, :planned_total_fee_reduction_issue, strip: true
      attribute :planned_total_fee_reduction_issue, :string

      jsonb_accessor :additional_info, :planned_total_fee_reduction_hint, strip: true
      attribute :planned_total_fee_reduction_hint, :string

      jsonb_accessor :additional_info, :planned_total_fee_reduction_comment, strip: true
      attribute :planned_total_fee_reduction_comment, :text

      # additional_info["finance_group_ids"]: {"<group id>" => "show,update"} -- the
      # finance actions a person may take on that group's page without a role in
      # it (doc/roles.md -> "Finance on a group's page"). Set by scripts or SQL.
      jsonb_accessor :additional_info, :finance_group_ids

      # Per-key writes to wsjrdp_user_preferences persist immediately (see
      # Wsjrdp::JsonbBackedHash). Declared before the jsonb_accessor so the
      # accessor routes through the same facade (ActiveRecord::Store reads/writes
      # via the public reader) and is immediate too.
      jsonb_backed_hash :wsjrdp_user_preferences
      jsonb_accessor :wsjrdp_user_preferences, :admin_tab, prefix: :wsjrdp_preference
      attribute :wsjrdp_preference_admin_tab, :string

      # The column is NOT NULL, so validates_by_schema (core person.rb) auto-adds
      # a presence validator -- but its {} default is blank?, which would make
      # every Person invalid and break all creation. Drop it.
      remove_schema_validations :wsjrdp_user_preferences, only: :presence

      # A decimal ARRAY column: validates_by_schema takes it for one number and
      # refuses every plan ("ist keine Zahl"). Its values come from a fee rule
      # (Wsjrdp2027::ParticipationFee), not from a form.
      remove_schema_validations :wsjrdp_raw_installments_eur, only: :numericality
      # The payment method goes with the plan: present exactly when a plan is,
      # direct debit unless chosen otherwise (the database checks the same).
      before_validation :_normalize_installments_payment_method

      # The tokens of one finance_group_ids entry, e.g. " show , update " ->
      # ["show", "update"]. Shared with the person log, which renders a change
      # of the field per group (Wsjrdp2027::PaperTrail::VersionDecorator).
      def self.finance_group_tokens(value)
        value.to_s.split(",").map(&:strip).compact_blank
      end

      # The tokens stored for the group in finance_group_ids: "show", "update".
      def finance_group_actions(group)
        Person.finance_group_tokens((finance_group_ids || {})[group.id.to_s])
      end

      # The people the Verwaltung page offers for a NEW finance-access entry:
      # whoever holds an ACTIVE role of a type finance_group_ids works for.
      # Role is default-scoped to the active roles, and joins(:roles) carries
      # that scope into the ON clause, so the join says it.
      #
      # A join and not `where(id: Role…select(:person_id))`: Role carries a
      # class attribute `id` (core TypeId), so a Role RELATION answers #id --
      # and Rails' predicate builder then reads that nil instead of building
      # the subquery, which silently matches nobody.
      def self.finance_group_candidates
        joins(:roles).where(roles: {type: FINANCE_GROUP_CANDIDATE_ROLE_TYPES})
          .distinct.order(:last_name, :first_name)
      end

      # This person's roles of those types, active ones only (Role is
      # default-scoped to them). What the Verwaltung page shows in its Rolle
      # column; empty for somebody the field does not work for.
      def finance_group_candidate_roles
        roles.select { |role| FINANCE_GROUP_CANDIDATE_ROLE_TYPES.include?(role.type) }
      end

      # Marks every document of the person that is not deleted yet (current and
      # superseded ones) as deleted, inside the transaction of the destroy. The
      # rows keep their subject, superseded_at and replaces.
      # The documents of a destroyed person stay, marked deleted (no
      # dependent above). The person's row is locked first: a document write
      # of the person (Wsjrdp2027::DocumentWrite) locks it before the slots,
      # and the same order here keeps the two from waiting for each other in
      # a circle (doc/wsjrdp/locked_change.md).
      def soft_delete_wsjrdp_documents
        ::Person.where(id: id).lock("FOR NO KEY UPDATE").pick(:id)
        now = Time.current
        wsjrdp_documents.where.not(status: WsjrdpDocument::DELETED).update_all(
          [
            "status = ?, deleted_at = ?, updated_at = ?, additional_info = additional_info || ?::jsonb",
            WsjrdpDocument::DELETED, now, now, {deleted_reason: "subject_destroyed"}.to_json
          ]
        )
      end

      # The group a person's pages draw when the URL names none
      # (/people/:id/status, ...): the primary group, else the first group
      # the person has a role in, else the root group -- the group of the
      # core's default_group_id, which /people/:id leads to.
      def default_group
        primary_group || groups.first || ::Group.root
      end

      def short_full_name
        first_names = first_name ? first_name.split : []
        name_parts = if !nickname.blank? && Set.new(first_names).include?(nickname)
          [nickname, last_name]
        else
          [first_names[0], last_name]
        end
        name_parts.select { |s| !s.blank? }.join(" ")
      end

      # The longest of the person's names that still fits into max_length: the
      # full name, the short one, the last name behind an initial
      # ("K. Muster"), and last the initials ("K. M."). Where even the initials
      # are too long they are cut -- a field with a hard limit (a SEPA
      # remittance, a Moss booking text) takes what it can hold, and something
      # identifying beats nothing.
      def name_within(max_length)
        max_length = [max_length.to_i, 0].max
        first_initial = first_name.to_s.split.first.to_s[0, 1]
        initials = [first_initial, last_name.to_s.strip[0, 1]]
          .compact_blank.map { |letter| "#{letter}." }.join(" ")
        initial_name = first_initial.blank? ? last_name.to_s.strip : "#{first_initial}. #{last_name}".strip
        [full_name, short_full_name, initial_name, initials]
          .compact_blank.find { |name| name.length <= max_length } || initials[0, max_length].to_s
      end

      def status_log_display
        [Settings.status[status].presence, "(#{status})"].compact.join(" ")
      end

      # The contract as the status page shows it: its label (Settings.contract_status),
      # since or on which day, the status as stored.
      def contract_status_display
        date = {"confirmed" => contract_confirmed_at, "ended" => contract_ended_at}[contract_status]
        since = date && "#{(contract_status == "ended") ? "am" : "seit"} #{I18n.l(date.to_date)}"
        [Settings.contract_status[contract_status].presence, since, "(#{contract_status})"].compact.join(" ")
      end

      def sepa_status_log_display
        [Settings.sepa_status[sepa_status].presence, "(#{sepa_status})"].compact.join(" ")
      end

      # passport_nationality ("Nationalität") holds a comma-separated list of
      # ISO codes ("DE, GB"). The form chooses them from a list
      # (passport_nationality_codes); an entry that is no code -- typed before
      # the codes, or sent by hand -- is kept as it is (Wsjrdp::CountryLookup).
      def passport_nationality_codes = Wsjrdp::CountryLookup.split(passport_nationality)

      def passport_nationality_codes=(values)
        self.passport_nationality = Wsjrdp::CountryLookup.codes_of(Array(values).join(","))
      end

      def nickname_or_short_first_name = nickname_or_short_first_name_with_source.first

      # The nickname, else the first of the first names, with where it comes
      # from: :nickname, :first_name (the only first name) or :first_names
      # (the first of several); [nil, nil] without either.
      def nickname_or_short_first_name_with_source
        return [nickname, :nickname] if nickname.present?

        first_names = first_name.to_s.split
        return [nil, nil] if first_names.empty?

        [first_names.first, (first_names.size > 1) ? :first_names : :first_name]
      end

      def short_first_name
        return nil if first_name.blank?
        first_names = first_name.split
        if nickname.present? && first_names.any? { |s| s == nickname || s.split("-").include?(nickname) }
          nickname
        else
          first_names.first
        end
      end

      def short_full_name_with_nickname
        f_name = short_first_name
        name_parts = [f_name, last_name]
        if nickname.present? && f_name != nickname
          name_parts << ["/", nickname]
        end
        name_parts.compact.join(" ")
      end

      def role_id_name
        [short_payment_role, id.to_s, short_full_name].compact.join(" ")
      end

      def link_name(length: 80)
        role_id_name
      end

      def full_buddy_id
        "#{buddy_id}-#{id}" if buddy_id.present?
      end

      def wsjrdp_role_by_primary_group
        case primary_group_id
        when 1, 47
          "CMT"
        when 2, 5
          "UL"
        when 3, 6
          "YP"
        when 4, 7
          "IST"
        when 45
          "BMT"
        when 46
          "YP"
        when 48
          "EXT"
        else
          "EXT"
        end
      end

      # "CMT→JPT" when the jamboree role differs from the one the contingent
      # role goes with (WSJRDP_ROLE_TO_NATURAL_WSJ_ROLE), nil otherwise.
      def role_difference
        contingent = wsjrdp_role
        jamboree = effective_wsj_role
        return nil if jamboree == "???" || jamboree == WSJRDP_ROLE_TO_NATURAL_WSJ_ROLE.fetch(contingent, contingent)

        "#{contingent}→#{jamboree}"
      end

      def wsjrdp_role
        if (role = raw_wsjrdp_role).present?
          role
        else
          role = short_payment_role
          case role
          when "IST"
            (primary_group_id == 45) ? "BMT" : "IST"
          when "???"
            wsjrdp_role_by_primary_group
          else
            role
          end
        end
      end

      # Whether the person is asked to order a uniform (uniform_order): the
      # adults, by wsjrdp_role.
      def uniform_order_available?
        UNIFORM_ORDER_WSJRDP_ROLES.include?(wsjrdp_role)
      end

      # Which team or unit the person belongs to, spelled the way the group
      # spells itself: the group_code of the most recent role's group. Ended
      # roles count -- after a deregistration the role is over, and the unit it
      # was in is exactly what the answer is about. Groups without a code (the
      # waiting lists, the regional IST groups) are skipped by construction, so
      # a coded group outranks an uncoded one however recent that is. Without
      # any coded group the role itself is the answer.
      def team_unit_code
        roles_unscoped
          .joins(:group)
          .where("groups.additional_info ->> 'group_code' <> ''")
          .order(Arel.sql("roles.start_on DESC NULLS LAST, roles.created_at DESC"))
          .pick(Arel.sql("groups.additional_info ->> 'group_code'")) || wsjrdp_role
      end

      # The payment role type of the roles in the primary group, nil when none
      # of them carries a fee. Not memoized: the roles change, and the
      # association cache is enough.
      def default_role_type_for_payment_role
        roles.select { |r| r.group_id == primary_group_id }.map(&:type).map(&WSJRDP_ROLE_TYPE_TO_PAYMENT_ROLE_TYPE_MAP).compact.first
      end

      def default_wsj_role
        roles.select { |r| r.group_id == primary_group_id }.map(&:type).map(&WSJRDP_ROLE_TYPE_TO_WSJ_ROLE_MAP).compact.first
      end

      # The payment role as the roles say it today: "EarlyPayer::" or
      # "RegularPayer::" before the payment role type. nil when the primary
      # group holds no role with a fee (no role yet, the root account, an
      # admin-only role) -- never half a value.
      def build_payment_role
        role_type = default_role_type_for_payment_role
        return if role_type.nil?

        "#{early_payer ? "EarlyPayer" : "RegularPayer"}::#{role_type}"
      end

      # Sets payment_role from the roles when it is missing, and with
      # rebuild: true in any case (every save while it is fluid, see
      # #payment_role_fluid?; the print). When the roles say nothing, the
      # stored value stays: nothing better is known, and it may have been set
      # by hand.
      def ensure_payment_role(rebuild: false)
        if rebuild || payment_role.nil?
          built = build_payment_role
          if built.nil?
            Rails.logger.debug { "keep payment_role=#{payment_role.inspect} (no role with a fee in the primary group)" }
          elsif built == payment_role
            Rails.logger.debug { "keep payment_role=#{payment_role.inspect}" }
          else
            self.payment_role = built
            Rails.logger.debug { "set payment_role=#{payment_role.inspect} (was #{payment_role_was.inspect})" }
          end
          if wsj_role.present?
            if wsj_role == default_wsj_role
              Rails.logger.debug { "keep wsj_role=#{wsj_role.inspect}" }
            else
              Rails.logger.debug { "keep wsj_role=#{wsj_role.inspect} (default_wsj_role=#{default_wsj_role.inspect})" }
            end
          else
            Rails.logger.debug { "keep blank wsj_role=#{wsj_role.inspect}" }
          end
        end
        payment_role
      end

      # payment_role follows the roles until the contract is printed: every
      # save rebuilds it (#maybe_update_payment_or_wsj_role), and so does
      # every change of a role (Wsjrdp2027::Role). The print freezes it.
      def payment_role_fluid?
        status.nil? || status == "registered"
      end

      def effective_wsj_role
        wsj_role || short_payment_role
      end

      # The contingent role of the payment role, short: YP, UL, IST, CMT, EXT
      # (SHORT_PAYMENT_ROLES); "???" for any other.
      def short_payment_role
        role = (payment_role || default_role_type_for_payment_role).to_s
        SHORT_PAYMENT_ROLES.find { |suffix, _short| role.ends_with?(suffix) }&.last || "???"
      end

      def cmt?
        ensure_payment_role.to_s.ends_with?("Root::Member")
      end

      def ul?
        ensure_payment_role.to_s.ends_with?("Unit::Leader")
      end

      def yp?
        ensure_payment_role.to_s.ends_with?("Unit::Member")
      end

      def ist?
        ensure_payment_role.to_s.ends_with?("Ist::Member")
      end

      def has_tag?(tag_name)
        tags.any? { |t| t.name == tag_name }
      end

      def hoc?
        has_tag?("HoC")
      end

      def ehoc?
        has_tag?("eHoC")
      end

      # Paid staff of the contingent, marked by the tag "Hauptamt".
      def paid_staff?
        has_tag?("Hauptamt")
      end

      def upload_complete?
        # Checks if the upload is complete
        #
        # New since 2025-11-14: The good conduct document is not
        # required for IST to consider the upload to be complete.
        if ul? || cmt?
          if upload_good_conduct_pdf.nil?
            return false
          end
        end

        if ul? || cmt?
          if upload_data_agreement_pdf.nil?
            return false
          end
        end

        if ul?
          if upload_recommendation_pdf.nil?
            return false
          end
        end

        %i[upload_contract_pdf upload_sepa_pdf upload_medical_pdf upload_passport_pdf upload_photo_permission_pdf]
          .all? { |fld| public_send(fld).present? }
      end

      def is_preallocated_ist
        super.presence || false
      end

      def is_preallocated_ist=(value)
        if value.blank? || value == 0 || value == "0"
          super(nil)
        else
          super(true)
        end
      end

      #
      # Accounting support
      #

      def sepa_mandate_id
        super.presence || "wsjrdp2027#{id}"
      end

      def sepa_mandate_id=(value)
        super
        super(nil) if value == "wsjrdp2027#{id}"
      end

      def sepa_mandate_id_change
        super&.map { |e| e.presence || "wsjrdp2027#{id}" }
      end

      def saved_change_to_sepa_mandate_id
        super&.map { |e| e.presence || "wsjrdp2027#{id}" }
      end

      def single_payment_contract?
        ensure_payment_role.to_s.start_with?("EarlyPayer")
      end

      # The fee, as the database computes it (migration 20261006200005) and as
      # the scripts and plain SQL read it: the regular full fee of the payment
      # role or its override; the total after both reductions or its override,
      # not below 0. nil until the first save. Cents are rounded half up from
      # the three decimals of the columns, as the scripts round them.
      def regular_full_fee_eur = wsjrdp_regular_full_fee

      def regular_full_fee_cents = eur_to_cents_or_nil(wsjrdp_regular_full_fee)

      def total_fee_eur = wsjrdp_total_fee

      def total_fee_cents = eur_to_cents_or_nil(wsjrdp_total_fee)

      # The total fee with another reduction in place of the active one: the
      # preview of a planned reduction. The database's formula, which the spec
      # pins to the column.
      def total_fee_eur_with_reduction(reduction_eur)
        return wsjrdp_total_fee_override if wsjrdp_total_fee_override

        [regular_full_fee_eur - reduction_eur - (wsjrdp_extra_total_fee_reduction || 0), 0].max
      end

      def total_fee_cents_with_reduction(reduction_eur) = eur_to_cents_or_nil(total_fee_eur_with_reduction(reduction_eur))

      # Reads the generated fee columns again after a save that changed one of
      # their inputs: the database computes them, the loaded record does not
      # see that by itself.
      def refresh_fee_columns
        regular, total = ::Person.unscoped.where(id: id).pick(:wsjrdp_regular_full_fee, :wsjrdp_total_fee)
        self[:wsjrdp_regular_full_fee] = regular
        self[:wsjrdp_total_fee] = total
        clear_attribute_changes(%w[wsjrdp_regular_full_fee wsjrdp_total_fee])
      end

      ##
      # Why the fee is not the regular one: how much was taken off, behind what
      # the reduction was granted for where that is known. Nil where the fee is
      # the regular one.
      def total_fee_reduction_text
        reduction = active_total_fee_reduction
        return nil if reduction == 0

        text = "reduziert um #{format_eur_de(reduction, space: "", zero_cents: "")}"
        hint = active_total_fee_reduction_hint
        hint.blank? ? text : "#{hint}: #{text}"
      end

      ##
      # Label for displaying total_fee_cents.
      #
      # The label gives some hints about a fee reduction if any applies.
      def total_fee_label(hint_sep: " ", space: " ")
        reduction_hint = total_fee_reduction_text
        return "Beitrag".html_safe if reduction_hint.nil?

        hint_sep = ERB::Util.html_escape(hint_sep)
        space = ERB::Util.html_escape(space)
        reduction_hint = ERB::Util.html_escape(reduction_hint).gsub(/\s+/, space).html_safe
        "Beitrag#{hint_sep}(#{reduction_hint})".html_safe
      end

      def total_fee_eur_text(hint_sep: " ", space: " ")
        reduction = active_total_fee_reduction
        hint = active_total_fee_reduction_hint
        total_fee_text = format_eur_de(total_fee_eur, space: space, zero_cents: "")
        if reduction != 0 && hint.present?
          total_fee_text = "#{total_fee_text}#{hint_sep}(#{hint})"
        end
        total_fee_text
      end

      ##
      # amount paid in cents
      def amount_paid_cents
        accounting_entries.map { |e| e.amount_cents }.sum
      end

      ##
      # Array of all installments as YearMonthEur
      def yme_list
        installments = active_fee_rule&.yme_list
        if !installments.nil?
          installments
        else
          ensure_payment_role
          WsjrdpPaymentPlan.kept.find_by(wsjrdp_role: wsjrdp_role, single_payment: early_payer || false,
            payment_method: Wsjrdp2027::ParticipationFee::DEFAULT_PAYMENT_METHOD)&.yme_list || []
        end
      end

      # Active total fee reduction

      def active_total_fee_reduction
        wsjrdp_total_fee_reduction || BigDecimal(0)
      end

      def active_total_fee_reduction=(value)
        self.wsjrdp_total_fee_reduction = value
      end

      def active_total_fee_reduction_issue
        wsjrdp_total_fee_reduction_issue
      end

      def active_total_fee_reduction_issue=(value)
        self.wsjrdp_total_fee_reduction_issue = value
      end

      def active_total_fee_reduction_hint
        wsjrdp_total_fee_reduction_hint
      end

      def active_total_fee_reduction_hint=(value)
        self.wsjrdp_total_fee_reduction_hint = value
      end

      def active_total_fee_reduction_comment
        wsjrdp_total_fee_reduction_comment
      end

      def active_total_fee_reduction_comment=(value)
        self.wsjrdp_total_fee_reduction_comment = value
      end

      # Planned total fee reduction

      def planned_total_fee_reduction
        val = super
        if val.present? && val != 0
          BigDecimal(val)
        end
      end

      def planned_total_fee_reduction=(value)
        super(value.to_s)
      end

      # The participation fee of the person (Wsjrdp2027::ParticipationFee),
      # one object per loaded person, like the core's #household.
      def participation_fee
        @participation_fee ||= Wsjrdp2027::ParticipationFee.new(self)
      end

      def reload(*)
        @participation_fee = nil
        @deregistration_input_invalid = nil
        super
      end

      #
      # active fee rule
      #

      def active_fee_rule
        _maybe_fetch_fee_rules
        @active_fee_rule
      end

      #
      # planned fee rule
      #

      # Forgets the fee rules fetched so far, after they changed
      # (Wsjrdp2027::ParticipationFee): the next reader fetches them anew.
      def forget_fee_rules
        @active_fee_rule = nil
        @planned_fee_rule = nil
        @fee_rules_fetched = false
      end

      def planned_fee_rule
        _maybe_fetch_fee_rules
        @planned_fee_rule
      end

      def ensure_planned_fee_rule
        _maybe_fetch_fee_rules
        if @planned_fee_rule.nil?
          @planned_fee_rule = Wsj27RdpFeeRule.new(people_id: id, status: "planned")
        end
        @planned_fee_rule
      end

      # The planned plan as the plan's form on the Beitrag page edits it
      # (Person::InstallmentsController): plan, issue, comment and payment
      # method of the planned fee rule.

      def planned_custom_installments_string
        planned_fee_rule&.custom_installments_string
      end

      def planned_custom_installments_string=(value)
        ensure_planned_fee_rule.custom_installments_string = value
      end

      def planned_custom_installments_issue
        planned_fee_rule&.custom_installments_issue
      end

      def planned_custom_installments_issue=(value)
        ensure_planned_fee_rule.custom_installments_issue = value.presence
      end

      def planned_custom_installments_comment
        planned_fee_rule&.custom_installments_comment
      end

      def planned_custom_installments_comment=(value)
        ensure_planned_fee_rule.custom_installments_comment = value.presence
      end

      # Direct debit unless chosen otherwise; it goes with the plan
      # (Wsj27RdpFeeRule).
      def planned_custom_installments_payment_method
        planned_fee_rule&.custom_installments_payment_method || Wsjrdp2027::ParticipationFee::DEFAULT_PAYMENT_METHOD
      end

      def planned_custom_installments_payment_method=(value)
        ensure_planned_fee_rule.custom_installments_payment_method = value.presence
      end

      def moss_invited_at
        super&.to_datetime
      end

      def moss_invited_at=(value)
        value = value.to_datetime if value.respond_to?(:to_datetime)
        super(value&.to_fs(:iso8601))
      end

      def moss_account?
        moss_email.present? && wsjrdp_email.present? && moss_invited_at.present?
      end

      # The deregistration the accessors below work on: the open row, else the
      # latest (WsjrdpDeregistration.current_for); nil for a person never
      # deregistered. A writer builds row 1 the first time it is given a value,
      # and the person's save saves it (autosave).
      def deregistration = WsjrdpDeregistration.current_for(wsjrdp_deregistrations.to_a)

      # Whether the current row takes changes of what the form says
      # (WsjrdpDeregistration#editable?); a person without a row does.
      def deregistration_editable? = deregistration.nil? || deregistration.editable?

      # What changed on the current row and is not saved yet, under the
      # person's accessor names: {"deregistration_issue" => [before, after]}.
      # The Abmeldung page's flash is made of it.
      def deregistration_changes
        row = deregistration
        return {} if row.nil? || !row.changed?

        changes = row.changes
        result = {}
        DEREGISTRATION_COLUMN_ATTRS.each do |attr, column|
          result[attr.to_s] = changes[column.to_s] if changes.key?(column.to_s)
        end
        if changes.key?("actual_compensation")
          result["deregistration_actual_compensation_cents"] =
            changes["actual_compensation"].map { |eur| eur && (eur * 100).round }
        end
        {"form_snapshot" => DEREGISTRATION_SNAPSHOT_ATTRS, "additional_info" => DEREGISTRATION_RECEIPT_ATTRS}
          .each do |column, attrs|
          next unless changes.key?(column)

          before, after = changes[column]
          before = (column == "additional_info") ? before.to_h[WsjrdpDeregistration::RECEIPT_KEY].to_h : before.to_h
          after = (column == "additional_info") ? after.to_h[WsjrdpDeregistration::RECEIPT_KEY].to_h : after.to_h
          attrs.each do |attr, key|
            result[attr.to_s] = [before[key], after[key]] unless before[key] == after[key]
          end
        end
        result
      end

      def deregistration_issue = deregistration&.issue

      def deregistration_issue=(value)
        write_deregistration(:issue, value.to_s.strip.presence)
      end

      def deregistration_requested_date = deregistration&.requested_date

      def deregistration_requested_date=(value)
        write_deregistration_date(:deregistration_requested_date, :requested_date, value)
      end

      def deregistration_effective_date = deregistration&.effective_date

      def deregistration_effective_date=(value)
        write_deregistration_date(:deregistration_effective_date, :effective_date, value)
      end

      def deregistration_reply_due_date = deregistration&.reply_due_date

      def deregistration_reply_due_date=(value)
        write_deregistration_date(:deregistration_reply_due_date, :reply_due_date, value)
      end

      def deregistration_actual_compensation_cents = deregistration&.actual_compensation_cents

      def deregistration_actual_compensation_cents=(value)
        read_deregistration_input(:deregistration_actual_compensation_cents, value, :not_a_number, ArgumentError,
          parse: ->(text) { text.blank? ? nil : Integer(text.to_s, 10) }) do |cents|
          row = deregistration_for_write(cents)
          row.actual_compensation_cents = cents if row
        end
      end

      # The amount in euros, as the Abmeldung form sends it (a dot, no
      # thousands separator). Replaces eur_attribute's writer, which raises
      # on an amount that is no number. FloatDomainError: BigDecimal reads
      # "NaN" and "Infinity", which have no cents.
      def deregistration_actual_compensation_eur=(value)
        read_deregistration_input(:deregistration_actual_compensation_eur, value, :not_a_number,
          ArgumentError, FloatDomainError, parse: method(:eur_to_cents_or_nil)) do |cents|
          self.deregistration_actual_compensation_cents = cents
        end
      end

      # Which day the bracket of section 7.2 T&R is read for: the day the
      # withdrawal was asked for, once that is known. Until then the answer
      # moves with the calendar, which is what `today` is -- the clock, not the
      # event, so a stored request date outranks it.
      def deregistration_compensation_date(today: nil)
        deregistration_requested_date || today || Time.zone.today
      end

      # The kind as written, nil without a row; the default a missing one
      # stands for in #deregistration_kind_or_default.
      def deregistration_kind = deregistration&.kind

      def deregistration_kind_or_default = deregistration&.kind_or_default || WsjrdpDeregistration::DEFAULT_KIND

      def deregistration_termination? = deregistration_kind_or_default == "termination"

      def deregistration_cancellation? = deregistration_kind_or_default == "cancellation"

      # What deregistration_requested_date is called for the kind at hand: the
      # day the person withdrew, the contingent terminated, or the registration
      # was cancelled.
      def deregistration_requested_date_label
        kind = deregistration_kind_or_default
        # A kind the form was refused for is shown again with its errors; it
        # reads as the default until it is corrected.
        kind = WsjrdpDeregistration::DEFAULT_KIND unless DEREGISTRATION_KINDS.include?(kind)
        I18n.t("people.deregistration_requested_date_labels.#{kind}")
      end

      # Blank is the default kind.
      def deregistration_kind=(value)
        write_deregistration(:kind, value.to_s.strip.presence, default: WsjrdpDeregistration::DEFAULT_KIND)
      end

      # The flag as stored: true (the default) or false.
      def deregistration_form_show_contractual_compensation = deregistration.nil? || deregistration.show_contractual_compensation

      def deregistration_form_show_contractual_compensation? = deregistration_form_show_contractual_compensation

      # nil (what a checked box is sent as) is the default, shown.
      def deregistration_form_show_contractual_compensation=(value)
        shown = ActiveModel::Type::Boolean.new.cast(value)
        write_deregistration(:show_contractual_compensation, shown.nil? ? nil : shown, default: true)
      end

      # What the made form captured (form_snapshot) and what the Moss receipt
      # carries (additional_info["refund_receipt"]).
      DEREGISTRATION_SNAPSHOT_ATTRS.each do |attr, key|
        define_method(attr) { deregistration_hash_value(:snapshot, attr, key) }
        define_method(:"#{attr}=") { |value| write_deregistration_hash(:snapshot, attr, key, value) }
      end
      DEREGISTRATION_RECEIPT_ATTRS.each do |attr, key|
        define_method(attr) { deregistration_hash_value(:receipt, attr, key) }
        define_method(:"#{attr}=") { |value| write_deregistration_hash(:receipt, attr, key, value) }
      end

      # What surrounds the receipt's text is none of it; whitespace alone is no
      # text.
      def deregistration_refund_receipt_text=(value)
        write_deregistration_hash(:receipt, :deregistration_refund_receipt_text, "text", value&.to_s&.strip.presence)
      end

      # The receipt's flag: absent is shown.
      def deregistration_refund_receipt_show_default_explanation?
        value = deregistration_refund_receipt_show_default_explanation
        value.nil? || ActiveModel::Type::Boolean.new.cast(value)
      end

      # The mails the Abmelde-Formular of the current row went out with
      # (Wsjrdp2027::DeregistrationFormSent), oldest first; [] for none.
      def deregistration_form_mailings = deregistration&.form_mailings || []

      # The compensation of section 7.2 T&R. A cancelled registration never
      # became a contract, so there is nothing the T&R could ask for.
      def deregistration_contractual_compensation_cents(today: nil)
        return 0 if deregistration_cancellation?

        compute_contractual_compensation_cents(
          total_fee_cents, today: deregistration_compensation_date(today: today)
        )
      end

      def deregistration_refund_cents(today: nil)
        compensation_cents = deregistration_actual_compensation_cents || deregistration_contractual_compensation_cents(today: today)
        [amount_paid_cents - compensation_cents, 0].max
      end

      def deregistration_open_cents(today: nil)
        compensation_cents = deregistration_actual_compensation_cents || deregistration_contractual_compensation_cents(today: today)
        [compensation_cents - amount_paid_cents, 0].max
      end

      # The fields a writer could not read: {error:, text:} (what was typed)
      # by field.
      def deregistration_input_invalid = @deregistration_input_invalid ||= {}

      # The date field shows what was typed where it could not be read
      # (StandardFormBuilder#date_value asks validates_timeliness' cache), so
      # a refused entry comes back as it was entered, not as the stored day.
      def timeliness_cache_attribute(name)
        deregistration_input_invalid.dig(name.to_sym, :text) || super
      end

      private

      # The row a writer writes to: the current one, or row 1 built for a value
      # that is not blank -- a form that sends nothing for a person never
      # deregistered leaves no row behind.
      def deregistration_for_write(value)
        row = deregistration
        return row if row
        return nil if value.nil? || value == ""

        wsjrdp_deregistrations.build(number: 1)
      end

      # One column of the current row; nil writes the column's default where
      # it has one. The default alone builds no row.
      def write_deregistration(column, value, default: nil)
        value = default if value.nil?
        row = (value == default) ? deregistration : deregistration_for_write(value)
        row&.public_send(:"#{column}=", value)
      end

      def deregistration_hash_value(hash, attr, key)
        row = deregistration
        return nil if row.nil?

        value = (hash == :snapshot) ? row.snapshot_value(key) : row.receipt_value(key)
        DEREGISTRATION_DATE_ATTRS.include?(attr) ? Wsjrdp::DateInput.parse(value) : value
      end

      def write_deregistration_hash(hash, attr, key, value)
        value = Wsjrdp::DateInput.parse(value) if DEREGISTRATION_DATE_ATTRS.include?(attr)
        value = value.iso8601 if value.is_a?(Date)
        row = deregistration_for_write(value)
        return if row.nil?

        (hash == :snapshot) ? row.write_snapshot_value(key, value) : row.write_receipt_value(key, value)
      end

      # A date column of the row from a writer, read by Wsjrdp::DateInput
      # (ISO, D.M.YYYY, D.M.YY, a Date; nil for blank).
      def write_deregistration_date(attr, column, value)
        read_deregistration_input(attr, value, :invalid, Wsjrdp::DateInput::Invalid,
          parse: Wsjrdp::DateInput.method(:parse)) { |date| write_deregistration(column, date) }
      end

      # Reads a writer's value with `parse` and yields what it read. A value
      # `parse` refuses (raising one of `refusals`) leaves the stored value:
      # the field is noted with its error and what was typed, for validation
      # (#validate_deregistration_input) and the form (#timeliness_cache_attribute).
      def read_deregistration_input(attr, value, error, *refusals, parse:)
        deregistration_input_invalid.delete(attr)
        read = parse.call(value)
      rescue *refusals
        deregistration_input_invalid[attr] = {error: error, text: value.to_s}
      else
        yield read
      end

      def validate_deregistration_input
        deregistration_input_invalid.each { |attr, invalid| errors.add(attr, invalid[:error]) }
      end

      def validate_iban_format
        return if sepa_iban.blank?

        normalized_iban = sepa_iban.gsub(/\s+/, "").upcase
        unless IBANTools::IBAN.valid?(normalized_iban)
          errors.add(:sepa_iban, I18n.t("people.finance_fields.invalid_iban"))
        end
      end

      def validate_buddy_id(field)
        buddy_id = send(field)
        return nil if buddy_id.blank?

        id_parts = buddy_id.match(BUDDY_ID_FORMAT)
        if id_parts.nil?
          errors.add(field, :invalid)
          return nil
        end

        buddy = Person.find_by(id: id_parts[:id])
        if buddy.nil? ||
            buddy.buddy_id != id_parts[:tag]
          errors.add(field, :invalid)
          return nil
        end

        if buddy == self
          errors.add(field, :buddy_self)
          return nil
        end

        buddy
      end

      def validate_buddy_id_ul
        buddy = validate_buddy_id(:buddy_id_ul)
        return if buddy.nil?

        unless buddy.ul?
          errors.add(:buddy_id_ul, :buddy_no_ul)
        end
      end

      def validate_buddy_id_yp
        buddy = validate_buddy_id(:buddy_id_yp)
        return if buddy.nil?

        unless buddy.yp?
          errors.add(:buddy_id_yp, :buddy_no_yp)
        end
      end

      # The contract follows status: a change to confirmed starts a contract
      # unless one is in force (a re-confirmation after a step back keeps
      # the first date), a change to deregistered ends the contract in force.
      # Every other change -- back to upload, deregistration_noted -- leaves
      # it as it is. A contract waiting for its replacement is replaced by
      # the confirmation and ends with a deregistration. Who confirmed is set
      # by the caller with the status
      # (Person::StatusController: current_user); without one, nobody -- not
      # the one who confirmed an earlier contract.
      def track_contract
        case status
        when "confirmed"
          return if contract_status == "confirmed"

          self.contract_status = "confirmed"
          self.contract_confirmed_at = Time.current
          self.contract_ended_at = nil
          self.contract_confirmed_by = nil unless contract_confirmed_by_type_changed? || contract_confirmed_by_id_changed?
        when "deregistered"
          return unless CONTRACT_IN_FORCE.include?(contract_status)

          self.contract_status = "ended"
          self.contract_ended_at = Time.current
        end
      end

      def maybe_update_payment_or_wsj_role
        # payment_role is fluid until we print.
        if payment_role_fluid?
          Rails.logger.tagged("#{id || "???"} #{short_full_name} (before_save :maybe_update_payment_or_wsj_role)") do
            Rails.logger.debug { "status=#{status.inspect}" }
            ensure_payment_role(rebuild: true)
          end
        end
      end

      def geocode_full_address
        results = Geocoder.search(full_address)

        if results.first
          self.latitude = results.first.latitude
          self.longitude = results.first.longitude
        end
      end

      def tag_good_conduct_missing
        unless ist? || ul? || cmt?
          return
        end
        Rails.logger.tagged("#{id} #{short_full_name}") do
          tag_name = ContractHelper::GOOD_CONDUCT_MISSING_TAG
          Rails.logger.debug { "status=#{status.inspect}" }
          Rails.logger.debug { "upload_good_conduct_pdf.nil?=#{upload_good_conduct_pdf.nil?.inspect}" }
          if upload_good_conduct_pdf.nil?
            # Before save: If self changes to "in_review", "reviewed"
            # or "confirmed" and the good conduct document is missing,
            # we ensure that the eFZ-Einsicht-fehlt tag is set.
            if %w[in_review reviewed confirmed].any?(status)
              Rails.logger.debug ActiveSupport::LogSubscriber.new.send(:color, "Add tag #{tag_name.inspect}", :magenta)
              tag_list.add(tag_name)
            end
          else
            # # Before save: If self changes to "reviewed" and some good
            # # conduct document is present, we ensure that the
            # # eFZ-Einsicht-fehlt tag is not set.
            # if %w[reviewed].any?(status)
            #   Rails.logger.debug ActiveSupport::LogSubscriber.new.send(:color, "Remove tag #{tag_name.inspect}", :magenta)
            #   tag_list.remove(tag_name)
            # end
          end
        end
      end

      def full_address
        [street, housenumber, zip_code, town, country].compact.join(", ")
      end

      def address_changed?
        street_changed? || housenumber_changed? || zip_code_changed? || town_changed? || country_changed?
      end

      def planned_fee_rule_changed?
        if @planned_fee_rule.nil?
          false
        else
          # A payment method without a plan is no change: the form always
          # sends one, and the rule drops it without a plan.
          ignored = %w[people_id status]
          ignored << "custom_installments_payment_method" unless @planned_fee_rule.custom_installments_plan?
          (@planned_fee_rule.changes.keys - ignored).any?
        end
      end

      def _maybe_fetch_fee_rules
        if !@fee_rules_fetched
          active_fee_rule, planned_fee_rule = fetch_fee_rules(self)
          @active_fee_rule ||= active_fee_rule
          @planned_fee_rule ||= planned_fee_rule
          @fee_rules_fetched = true
        end
      end

      def _normalize_installments_payment_method
        self.wsjrdp_installments_payment_method =
          unless wsjrdp_raw_installments_eur.nil?
            wsjrdp_installments_payment_method.presence || Wsjrdp2027::ParticipationFee::DEFAULT_PAYMENT_METHOD
          end
      end

      def _save_planned_fee_rule
        rule = planned_fee_rule
        if rule.people_id.nil?
          rule.people_id = id
        end
        rule.save
      end
    end
  end
end

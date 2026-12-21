# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class MoveMossMasterRecordsIntoOwnTables < ActiveRecord::Migration[7.1]
  NUMBER_TABLES = {wsjrdp_personal_accounts: "personal_account", wsjrdp_ledger_accounts: "ledger_account",
                   wsjrdp_cost_centers: "cost_center", wsjrdp_spheres: "sphere"}.freeze
  BOOKING_COLUMNS = {
    wsjrdp_personal_accounts: %w[account_number offsetting_account_number],
    wsjrdp_ledger_accounts: %w[account_number offsetting_account_number],
    wsjrdp_cost_centers: %w[cost_center_number secondary_cost_center_number],
    wsjrdp_spheres: %w[sphere_number]
  }.freeze
  FORMAT = "number ~ '^[A-Za-z0-9]+$' OR (ascii(number) BETWEEN 33 AND 126 AND number !~ '^[A-Za-z0-9]')"
  ORGANISATION = "ee55d234-7890-4bd2-8617-5f2f4c1d605a"
  COST_CENTER_DIMENSION = "00000000-0000-0000-0000-000000000001"
  COST_CARRIER_DIMENSION = "00000000-0000-0000-0000-000000000002"
  LISTS_WITH_STATUS = %i[moss_dimensions moss_teams moss_users moss_payment_terms moss_tax_rates].freeze
  OTHER_MOSS_COLUMNS = "Fields of a Moss export without a column of their own"
  UPLOAD_KINDS = {moss_suppliers: ["Lieferantenliste", 210], moss_cost_centers: ["Kostenstellen", 220],
                  moss_cost_carriers: ["Kostenträger", 230], moss_expense_accounts: ["Sachkonten", 240]}.freeze
  SUPPLIER_DEFAULTS = %w[team expense_account cost_center cost_carrier payment_term vat_rate].freeze
  DROPPED = {
    wsjrdp_cost_centers: %i[moss_status manager_name manager_person_id visibility moss_created_at moss_updated_at
      moss_organisation_uuid],
    wsjrdp_spheres: %i[moss_status manager_name manager_person_id visibility moss_created_at moss_updated_at
      moss_organisation_uuid],
    wsjrdp_ledger_accounts: %i[visibility moss_status moss_category other_moss_columns moss_created_at
      moss_updated_at moss_organisation_uuid],
    wsjrdp_personal_accounts: %i[visibility moss_status moss_type moss_account_holder_name moss_default_currency
      moss_vat_id moss_default_payment_method moss_default_ledger_account_number moss_default_cost_center_number
      moss_default_sphere_number moss_default_team_name other_moss_columns moss_created_at moss_updated_at
      moss_organisation_uuid] + SUPPLIER_DEFAULTS.map { |name| :"default_moss_#{name}_uuid" },
    wsjrdp_sub_cost_centers: %i[visibility]
  }.freeze

  def up
    change_number_format
    create_dimension_items
    create_expense_accounts
    create_suppliers
    copy_moss_rows
    change_moss_lists
    add_number_status
    remove_foreign_key :wsjrdp_cost_centers, :people, column: :manager_person_id
    remove_foreign_key :wsjrdp_spheres, :people, column: :manager_person_id
    DROPPED.each { |table, columns| remove_columns table, *columns }
    NUMBER_TABLES.each_key do |table|
      change_column_comment table, :moss_uuid, "UUID of the Moss record that owns the number"
    end
    add_upload_kinds
  end

  def down = raise(ActiveRecord::IrreversibleMigration)

  private

  def change_number_format
    remove_check_constraint :wsjrdp_personal_accounts, name: "chk_personal_account_number_six_digits"
    remove_check_constraint :wsjrdp_personal_accounts, name: "chk_personal_account_kind_matches_number"
    remove_check_constraint :wsjrdp_ledger_accounts, name: "chk_ledger_account_number_not_personal_account"
    NUMBER_TABLES.each do |table, name|
      refuse_rows(table, "NOT (#{FORMAT})")
      add_check_constraint table, FORMAT, name: "chk_#{name}_number_format"
    end
  end

  def refuse_rows(table, condition)
    numbers = select_values("SELECT number FROM #{table} WHERE #{condition} ORDER BY number LIMIT 20")
    return if numbers.empty?

    raise ActiveRecord::MigrationError, "#{table} has numbers that are neither letters and digits nor special; " \
      "first numbers: #{numbers.join(", ")}. Rename them first."
  end

  def create_dimension_items
    create_moss_table :moss_dimension_items, "Items of the Moss dimensions (API /v1/dimensions/{id}/items)" do |t|
      t.uuid :moss_dimension_item_uuid, null: false, comment: "Moss item id. Sources: API (`id`)"
      t.uuid :moss_dimension_uuid, null: false, comment: "Moss dimension of the item. Sources: API (`dimensionId`)"
      moss_record_columns(t)
      t.string :manager_name, comment: "Manager of the item. Sources: CSV"
      t.references :manager_person, foreign_key: {to_table: :people, on_delete: :nullify},
        comment: "Hitobito person managing the item. Sources: Hitobito"
      t.uuid :manager_moss_user_uuid,
        comment: "Moss user whose field \"Verwaltet Kostenstelle\" or \"Verwaltet Sphäre\" names the item. Sources: none yet"
      t.index [:moss_dimension_uuid, :code]
    end
  end

  def create_expense_accounts
    create_moss_table :moss_expense_accounts, "Moss expense accounts (API /v1/expense-accounts)" do |t|
      t.uuid :moss_expense_account_uuid, null: false, comment: "Moss expense account id. Sources: API (`id`)"
      moss_record_columns(t)
      t.string :category, comment: "Category, e.g. OTHER or TRAVEL_AND_TRANSPORTATION. Sources: CSV, MCP"
    end
  end

  def create_suppliers
    create_moss_table :moss_suppliers, "Moss suppliers (API /v1/suppliers)" do |t|
      t.uuid :moss_supplier_uuid, null: false, comment: "Moss supplier id. Sources: API (`id`)"
      moss_record_columns(t)
      supplier_columns(t)
      SUPPLIER_DEFAULTS.each do |name|
        t.uuid :"default_#{name}_uuid", comment: "Supplier's default #{name.tr("_", " ")}. Sources: API"
        t.index :"default_#{name}_uuid", where: "default_#{name}_uuid IS NOT NULL"
      end
    end
  end

  def supplier_columns(t)
    t.string :supplier_type, comment: "Type, e.g. COMPANY or EMPLOYEE. Sources: CSV"
    t.string :account_holder_name, comment: "Account holder. Sources: CSV"
    t.string :currency, comment: "Default currency. Sources: API (`currency`), CSV"
    t.string :vat_id, comment: "VAT ID. Sources: API (`vatIdNo`), CSV"
    t.string :default_payment_method, comment: "Default payment method, e.g. SEPA. Sources: API, CSV"
    t.string :iban, comment: "Sources: API, CSV, MCP (masked for employees: never written as NULL from there)"
    t.string :bic, comment: "Sources: API, CSV"
    t.string :street, comment: "Sources: API (`address.streetAddress`), CSV"
    t.string :address_second_line, comment: "Sources: API (`address.addressLine2`), CSV"
    t.string :post_code, comment: "Sources: API (`address.postCode`), CSV"
    t.string :city, comment: "Sources: API (`address.city`), CSV"
    t.string :country, comment: "Sources: API (`address.country`), CSV"
    t.string :account_number, comment: "Account number of a GBP/UK supplier. Sources: API, MCP"
    t.string :sort_code, comment: "Sort code of a GBP/UK supplier. Sources: API, MCP"
  end

  def create_moss_table(table, comment)
    create_table table, comment: comment do |t|
      t.uuid :moss_organisation_uuid, default: ORGANISATION, comment: "Sources: API (`organisationId`)"
      yield t
      t.jsonb :other_moss_columns, default: {}, null: false, comment: OTHER_MOSS_COLUMNS
      t.datetime :moss_created_at, comment: "Sources: API (`createTime`)"
      t.datetime :moss_updated_at, comment: "Sources: API (`updateTime`)"
      t.datetime :last_seen_at, comment: "Last sync that returned the row"
      t.datetime :moss_removed_at, comment: "Set when a sync no longer returned the row; cleared when it comes back"
      t.text :comment, default: "", null: false, comment: "Hitobito's own note on the row"
      t.jsonb :additional_info, default: {}, null: false
      t.timestamps
      t.index :"#{table.to_s.singularize}_uuid", unique: true
      t.index :code
    end
  end

  def moss_record_columns(t)
    t.string :code, comment: "Code as Moss has it. Sources: API (`code`), CSV"
    t.string :name, comment: "Sources: API (`name`), CSV"
    t.string :moss_status, comment: "Status as Moss sends it: ACTIVE, DEACTIVATED, DELETED, ... Sources: API, CSV"
  end

  def copy_moss_rows
    copy(:moss_dimension_items, :wsjrdp_cost_centers,
      "moss_dimension_item_uuid" => "moss_uuid", "moss_dimension_uuid" => "'#{COST_CENTER_DIMENSION}'",
      "manager_name" => "manager_name", "manager_person_id" => "manager_person_id")
    copy(:moss_dimension_items, :wsjrdp_spheres,
      "moss_dimension_item_uuid" => "moss_uuid", "moss_dimension_uuid" => "'#{COST_CARRIER_DIMENSION}'",
      "manager_name" => "manager_name", "manager_person_id" => "manager_person_id")
    copy(:moss_expense_accounts, :wsjrdp_ledger_accounts,
      "moss_expense_account_uuid" => "moss_uuid", "category" => "moss_category",
      "other_moss_columns" => "other_moss_columns")
    copy(:moss_suppliers, :wsjrdp_personal_accounts, supplier_copy_columns)
  end

  def supplier_copy_columns
    {"moss_supplier_uuid" => "moss_uuid", "supplier_type" => "moss_type",
     "account_holder_name" => "moss_account_holder_name", "currency" => "moss_default_currency",
     "vat_id" => "moss_vat_id", "default_payment_method" => "moss_default_payment_method",
     "other_moss_columns" => "other_moss_columns"}
      .merge(%w[iban bic street address_second_line post_code city country].index_with(&:itself))
      .merge(SUPPLIER_DEFAULTS.to_h { |name| ["default_#{name}_uuid", "default_moss_#{name}_uuid"] })
  end

  # A row without Moss status is a record Moss no longer has: it is removed now.
  def copy(target, source, columns)
    columns = columns.merge("moss_organisation_uuid" => "moss_organisation_uuid", "code" => "number",
      "name" => "name", "moss_status" => "UPPER(moss_status)", "moss_created_at" => "moss_created_at",
      "moss_updated_at" => "moss_updated_at",
      "moss_removed_at" => "CASE WHEN moss_status IS NULL THEN CURRENT_TIMESTAMP END",
      "created_at" => "CURRENT_TIMESTAMP", "updated_at" => "CURRENT_TIMESTAMP")
    execute <<~SQL.squish
      INSERT INTO #{target} (#{columns.keys.join(", ")})
      SELECT #{columns.values.join(", ")} FROM #{source} WHERE moss_uuid IS NOT NULL
    SQL
  end

  def change_moss_lists
    (LISTS_WITH_STATUS + [:moss_departments]).each do |table|
      add_column table, :other_moss_columns, :jsonb, default: {}, null: false, comment: OTHER_MOSS_COLUMNS
    end
    LISTS_WITH_STATUS.each { |table| rename_column table, :status, :moss_status }
    {moss_users: "user", moss_teams: "team"}.each do |table, name|
      add_column table, :default_cost_center_uuid, :uuid,
        comment: "Default cost center set on the #{name} (a moss_dimension_item_uuid). Sources: MCP"
    end
    change_dimension_number_model
  end

  def change_dimension_number_model
    rename_column :moss_dimensions, :items_table, :number_model
    change_column_comment :moss_dimensions, :number_model,
      "Model of the Hitobito numbers the items own (WsjrdpCostCenter, WsjrdpSphere); NULL = none; set by an admin"
    execute <<~SQL
      UPDATE moss_dimensions SET number_model = CASE moss_dimension_uuid
        WHEN '#{COST_CENTER_DIMENSION}' THEN 'WsjrdpCostCenter' WHEN '#{COST_CARRIER_DIMENSION}' THEN 'WsjrdpSphere' END
    SQL
    add_index :moss_dimensions, :number_model, unique: true, where: "number_model IS NOT NULL"
  end

  def add_number_status
    NUMBER_TABLES.merge(wsjrdp_sub_cost_centers: "sub_cost_center").each_key do |table|
      add_column table, :status, :string, default: "active", null: false,
        comment: "Where the number shows; set by the Moss sync or by hand"
      execute "UPDATE #{table} SET status = #{status_source(table)}"
    end
    NUMBER_TABLES.each_key do |table|
      add_column table, :datev_seen_at, :datetime,
        comment: "Creation time of the last DATEV file that contained the number"
    end
  end

  # First match wins: visibility, then a booking, then the Moss status. A
  # number whose Moss record is gone counts as deleted.
  def status_source(table)
    visibility = ["WHEN visibility = 'visible' THEN 'active'", "WHEN visibility = 'hidden' THEN 'deactivated'"]
    moss = ["WHEN LOWER(moss_status) IN ('active', 'deactivated', 'deleted') THEN LOWER(moss_status)",
      "WHEN moss_uuid IS NOT NULL THEN 'deleted'"]
    columns = BOOKING_COLUMNS[table]
    cases = columns ? visibility + [booked(table, columns), *moss] : visibility
    "CASE #{cases.join(" ")} ELSE 'active' END"
  end

  def booked(table, columns)
    used = columns.map { |column| "b.#{column} = #{table}.number" }.join(" OR ")
    "WHEN EXISTS (SELECT 1 FROM datev_bookings b WHERE #{used}) THEN 'active'"
  end

  def add_upload_kinds
    UPLOAD_KINDS.each do |kind, (label, position)|
      execute <<~SQL
        INSERT INTO wsjrdp_document_kinds
          (subject_type, key, secondary_key, label, description, readable_by, position, created_at, updated_at)
        VALUES ('WsjrdpSyncRun', 'sync_upload', '#{kind}', 'Moss-Export: #{label}',
          'Hochgeladen in einen Lauf der Synchronisation (Moss CSV).', ARRAY['finance']::varchar[], #{position},
          NOW(), NOW())
        ON CONFLICT (subject_type, key, secondary_key) DO NOTHING
      SQL
    end
  end
end

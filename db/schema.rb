# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_12_25_000500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "accounting_entries", force: :cascade do |t|
    t.integer "subject_id", null: false
    t.integer "author_id", null: false
    t.integer "amount_cents", null: false
    t.string "description", null: false
    t.datetime "created_at", precision: nil
    t.string "subject_type", default: "Person"
    t.string "author_type", default: "Person"
    t.bigint "payment_initiation_id"
    t.bigint "direct_debit_payment_info_id"
    t.bigint "direct_debit_pre_notification_id"
    t.text "comment", default: "", null: false
    t.string "amount_currency", default: "EUR", null: false
    t.datetime "updated_at"
    t.date "value_date", null: false
    t.string "endtoend_id"
    t.bigint "reversed_by_id"
    t.bigint "reverses_id"
    t.string "new_sepa_status", default: "ok"
    t.string "mandate_id"
    t.date "mandate_date"
    t.string "debit_sequence_type", comment: "SEPA direct debit sequence type"
    t.string "cdtr_name"
    t.string "cdtr_iban"
    t.string "cdtr_bic"
    t.string "cdtr_address"
    t.string "dbtr_name"
    t.string "dbtr_iban"
    t.string "dbtr_bic"
    t.string "dbtr_address"
    t.integer "pre_notified_amount_cents"
    t.string "creditor_id"
    t.jsonb "additional_info", default: {}
    t.string "return_reason"
    t.bigint "camt_transaction_id"
    t.date "booking_date", null: false
    t.bigint "datev_booking_id", comment: "Optional 1:1 (<-> datev_bookings)"
    t.jsonb "datev_booking_link_meta", default: {}, null: false
    t.bigint "moss_booking_id"
    t.jsonb "moss_booking_link_meta", default: {}, null: false
    t.jsonb "camt_transaction_link_meta", default: {}, null: false
    t.bigint "payment_notice_id"
    t.index ["author_type", "author_id"], name: "index_accounting_entries_on_author_type_and_author_id"
    t.index ["camt_transaction_id"], name: "index_accounting_entries_on_camt_transaction_id"
    t.index ["datev_booking_id"], name: "index_accounting_entries_on_datev_booking_id", unique: true
    t.index ["direct_debit_payment_info_id"], name: "index_accounting_entries_on_direct_debit_payment_info_id"
    t.index ["direct_debit_pre_notification_id"], name: "index_accounting_entries_on_direct_debit_pre_notification_id"
    t.index ["endtoend_id"], name: "index_accounting_entries_on_endtoend_id"
    t.index ["moss_booking_id"], name: "index_accounting_entries_on_moss_booking_id"
    t.index ["payment_initiation_id"], name: "index_accounting_entries_on_payment_initiation_id"
    t.index ["payment_notice_id"], name: "index_accounting_entries_on_payment_notice_id"
    t.index ["reversed_by_id"], name: "index_accounting_entries_on_reversed_by_id"
    t.index ["reverses_id"], name: "index_accounting_entries_on_reverses_id"
    t.index ["subject_type", "subject_id"], name: "index_accounting_entries_on_subject_type_and_subject_id"
  end

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "additional_emails", id: :serial, force: :cascade do |t|
    t.string "contactable_type", null: false
    t.integer "contactable_id", null: false
    t.string "email", null: false
    t.string "label"
    t.boolean "public", default: true, null: false
    t.boolean "mailings", default: true, null: false
    t.string "kind"
    t.boolean "sepa_mailings", default: false, null: false
    t.boolean "hidden", default: false, null: false
    t.boolean "public_is_locked", default: false, null: false
    t.boolean "mailings_is_locked", default: false, null: false
    t.boolean "invoices_is_locked", default: false, null: false
    t.boolean "sepa_mailings_is_locked", default: false, null: false
    t.boolean "destroy_is_disabled", default: false, null: false
    t.integer "position", default: 0, null: false
    t.jsonb "additional_info", default: {}
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, COALESCE((email)::text, ''::text))", stored: true
    t.index ["contactable_id", "contactable_type", "kind"], name: "index_additional_emails_on_on_contactable_and_kind", unique: true, where: "(kind IS NULL)"
    t.index ["contactable_id", "contactable_type"], name: "index_additional_emails_on_contactable_id_and_contactable_type"
    t.index ["search_column"], name: "additional_emails_search_column_gin_idx", using: :gin
  end

  create_table "addresses", force: :cascade do |t|
    t.string "street_short", limit: 128, null: false
    t.string "street_short_old", limit: 128, null: false
    t.string "street_long", limit: 128, null: false
    t.string "street_long_old", limit: 128, null: false
    t.string "town", limit: 128, null: false
    t.integer "zip_code", null: false
    t.string "state", limit: 128, null: false
    t.text "numbers"
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, ((((((COALESCE((street_short)::text, ''::text) || ' '::text) || COALESCE((town)::text, ''::text)) || ' '::text) || COALESCE((zip_code)::text, ''::text)) || ' '::text) || COALESCE(numbers, ''::text)))", stored: true
    t.index ["search_column"], name: "addresses_search_column_gin_idx", using: :gin
    t.index ["zip_code", "street_short"], name: "index_addresses_on_zip_code_and_street_short"
  end

  create_table "assignments", force: :cascade do |t|
    t.bigint "person_id", null: false
    t.bigint "creator_id", null: false
    t.string "title", null: false
    t.text "description", null: false
    t.string "attachment_type"
    t.integer "attachment_id"
    t.date "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_assignments_on_creator_id"
    t.index ["person_id"], name: "index_assignments_on_person_id"
  end

  create_table "async_download_files", force: :cascade do |t|
    t.string "name", null: false
    t.string "filetype"
    t.integer "progress"
    t.integer "person_id", null: false
    t.string "timestamp", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "background_job_log_entries", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "job_name", null: false
    t.bigint "group_id"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.integer "attempt"
    t.string "status"
    t.json "payload"
    t.index ["group_id"], name: "index_background_job_log_entries_on_group_id"
    t.index ["job_id", "attempt"], name: "index_background_job_log_entries_on_job_id_and_attempt", unique: true
    t.index ["job_id"], name: "index_background_job_log_entries_on_job_id"
    t.index ["job_name"], name: "index_background_job_log_entries_on_job_name"
  end

  create_table "calendar_groups", force: :cascade do |t|
    t.bigint "calendar_id", null: false
    t.bigint "group_id", null: false
    t.boolean "excluded", default: false
    t.boolean "with_subgroups", default: false
    t.string "event_type"
    t.index ["calendar_id"], name: "index_calendar_groups_on_calendar_id"
    t.index ["group_id"], name: "index_calendar_groups_on_group_id"
  end

  create_table "calendar_tags", force: :cascade do |t|
    t.bigint "calendar_id", null: false
    t.integer "tag_id", null: false
    t.boolean "excluded", default: false
    t.index ["calendar_id"], name: "index_calendar_tags_on_calendar_id"
  end

  create_table "calendars", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "group_id", null: false
    t.text "description"
    t.string "token", null: false
    t.index ["group_id"], name: "index_calendars_on_group_id"
  end

  create_table "cors_origins", force: :cascade do |t|
    t.string "auth_method_type"
    t.bigint "auth_method_id"
    t.string "origin", null: false
    t.index ["auth_method_type", "auth_method_id"], name: "index_cors_origins_on_auth_method_type_and_auth_method_id"
    t.index ["origin"], name: "index_cors_origins_on_origin"
  end

  create_table "custom_content_translations", force: :cascade do |t|
    t.integer "custom_content_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "label", null: false
    t.string "subject"
    t.index ["custom_content_id"], name: "index_custom_content_translations_on_custom_content_id"
    t.index ["locale"], name: "index_custom_content_translations_on_locale"
  end

  create_table "custom_contents", id: :serial, force: :cascade do |t|
    t.string "key", null: false
    t.string "placeholders_required"
    t.string "placeholders_optional"
  end

  create_table "datev_booking_batches", comment: "DATEV Buchungsstapel (Primanota): one row per batch = one DTVF export file", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "consultant_number", null: false, comment: "DATEV Berater number (header field 11)"
    t.string "client_number", null: false, comment: "DATEV Mandant number (header field 12)"
    t.date "period_from", null: false, comment: "DATEV Datum von (header field 15): start of the batch period"
    t.date "period_to", null: false, comment: "DATEV Datum bis (header field 16): end of the period; its month + year form the Primanota number"
    t.string "label", null: false, comment: "DATEV Bezeichnung (header field 17), e.g., Einzüge Januar 2026"
    t.date "financial_year_start", comment: "DATEV WJ-Beginn (header field 13)"
    t.string "primanota_number", comment: "Reconstructed Primanota number MM-YYYY/NNNN (month from period_to + running number within the export); display value, NOT part of the identity"
    t.datetime "datev_created_at", comment: "DATEV Erzeugt am (header field 6); stored, but NOT used as a reliable change signal"
    t.string "origin_indicator", comment: "DATEV Herkunft (header field 8), e.g. RE or SV"
    t.integer "ledger_account_number_length", comment: "DATEV Sachkontenlänge (header field 14)"
    t.integer "booking_type", comment: "DATEV Buchungstyp (header field 19): 1 = Finanzbuchführung"
    t.boolean "is_finalized", default: false, null: false, comment: "DATEV Festschreibung (header field 21): true = batch immutable (GoBD)"
    t.string "base_currency", default: "EUR", null: false, comment: "DATEV base currency WKZ (header field 22); EUR enforced by check constraint"
    t.string "datev_chart_of_accounts_number", comment: "DATEV Sachkontenrahmen / SKR (header field 27), e.g. 42"
    t.string "source_file", comment: "name of the file we read the Buchungsstapel from"
    t.jsonb "header_raw", default: {}, null: false, comment: "All header fields, keyed by their 1-based DATEV field number (incl. undocumented fields)"
    t.string "import_export", null: false, comment: "import = reading into Hitobito, export = writing from Hitobito"
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.index ["consultant_number", "client_number", "period_from", "period_to", "label"], name: "index_datev_booking_batches_on_identity", unique: true
    t.check_constraint "base_currency::text = 'EUR'::text", name: "chk_datev_booking_batch_base_currency"
  end

  create_table "datev_bookings", comment: "DATEV bookings: one row per booking of the imported Buchungsstapel exports", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.bigint "datev_booking_batch_id", comment: "Optional n:1 (<-> datev_booking_batches): the Buchungsstapel/Primanota this booking came from"
    t.uuid "buchungs_guid", null: false, comment: "DATEV Buchungs GUID (record field 103): stable, unique per-booking key; upsert key of the importer"
    t.string "account_number", null: false, comment: "DATEV Konto"
    t.string "offsetting_account_number", null: false, comment: "DATEV Gegenkonto"
    t.string "original_account_number", comment: "Original DATEV Konto if mapped on import"
    t.string "original_offsetting_account_number", comment: "Original DATEV Gegenkonto if mapped on import"
    t.string "account_kind", null: false, comment: "DATEV Kontenart of account_number"
    t.string "offsetting_account_kind", null: false, comment: "DATEV Kontenart of offsetting_account_number"
    t.virtual "account_type", type: :string, comment: "Target class of the polymorphic `account` association", as: "\nCASE\n    WHEN ((account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.virtual "offsetting_account_type", type: :string, comment: "Target class of the polymorphic `offsetting_account` association", as: "\nCASE\n    WHEN ((offsetting_account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.decimal "base_amount", precision: 20, scale: 3, null: false, comment: "Sign-less booking amount in the base currency (EUR): DATEV Basis-Umsatz for foreign-currency bookings, else the Umsatz"
    t.string "debit_credit", null: false, comment: "Debit/credit indicator derived from DATEV S/H: D = debit, C = credit"
    t.string "base_currency", default: "EUR", null: false, comment: "Base/ledger currency: DATEV WKZ Basis-Umsatz for foreign-currency bookings, else WKZ Umsatz; the importer refuses non-EUR values"
    t.virtual "signed_base_amount", type: :decimal, precision: 20, scale: 3, comment: "Signed booking value in the base currency (EUR) from the account (Konto) perspective (incoming +, outgoing -)", as: "((base_amount * (\nCASE\n    WHEN ((debit_credit)::text = 'C'::text) THEN '-1'::integer\n    ELSE 1\nEND)::numeric) * (\nCASE\n    WHEN ((account_kind)::text = ANY (ARRAY[('INCOME'::character varying)::text, ('EXPENSE'::character varying)::text])) THEN '-1'::integer\n    ELSE 1\nEND)::numeric)", stored: true
    t.virtual "signed_offsetting_base_amount", type: :decimal, precision: 20, scale: 3, comment: "Signed booking value in the base currency (EUR) from the offsetting (Gegenkonto) perspective, same sign convention as signed_base_amount", as: "(((- base_amount) * (\nCASE\n    WHEN ((debit_credit)::text = 'C'::text) THEN '-1'::integer\n    ELSE 1\nEND)::numeric) * (\nCASE\n    WHEN ((offsetting_account_kind)::text = ANY (ARRAY[('INCOME'::character varying)::text, ('EXPENSE'::character varying)::text])) THEN '-1'::integer\n    ELSE 1\nEND)::numeric)", stored: true
    t.string "posting_text", comment: "Display/working posting text; initially copied from original_posting_text (with mojibake repair for the 2025 KOST1=9500/Konto=1200 batch), then hand-editable and left untouched on re-import"
    t.string "original_posting_text", comment: "DATEV Buchungstext"
    t.string "cost_center_number", comment: "DATEV KOST1 (year <= 2025) or KOST2 (year >= 2026)"
    t.string "sphere_number", comment: "Tax sphere (steuerliche Sphäre): year >= 2026 (SKR42) from DATEV KOST1; year <= 2025 defaults to 3 (Zweckbetrieb)"
    t.string "original_kost1", comment: "DATEV KOST1"
    t.string "original_kost2", comment: "DATEV KOST2"
    t.string "document_field_1", comment: "DATEV Belegfeld 1"
    t.string "document_field_2", comment: "DATEV Belegfeld 2"
    t.date "booking_date", null: false, comment: "DATEV Belegdatum"
    t.date "service_date", comment: "DATEV Leistungsdatum"
    t.boolean "is_finalized", default: false, null: false, comment: "DATEV Festschreibung record column: true only when the export explicitly marks the booking festgeschrieben (GoBD); empty/0 -> false"
    t.boolean "is_general_reversal", default: false, null: false, comment: "DATEV Generalumkehr (GU) record column: true = reversal posting (exported side-flipped; no extra sign factor needed)"
    t.decimal "transaction_amount", precision: 20, scale: 3, null: false, comment: "DATEV Umsatz (record field 1, sign-less) in the transaction currency; equals base_amount for EUR bookings"
    t.string "transaction_currency", default: "EUR", null: false, comment: "DATEV WKZ Umsatz (record field 3): currency the booking was entered in (mostly EUR, else e.g. PLN)"
    t.virtual "signed_transaction_amount", type: :decimal, precision: 20, scale: 3, comment: "Signed booking value in the transaction currency from the account (Konto) perspective", as: "((transaction_amount * (\nCASE\n    WHEN ((debit_credit)::text = 'C'::text) THEN '-1'::integer\n    ELSE 1\nEND)::numeric) * (\nCASE\n    WHEN ((account_kind)::text = ANY (ARRAY[('INCOME'::character varying)::text, ('EXPENSE'::character varying)::text])) THEN '-1'::integer\n    ELSE 1\nEND)::numeric)", stored: true
    t.virtual "signed_offsetting_transaction_amount", type: :decimal, precision: 20, scale: 3, comment: "Signed booking value in the transaction currency from the offsetting (Gegenkonto) perspective", as: "(((- transaction_amount) * (\nCASE\n    WHEN ((debit_credit)::text = 'C'::text) THEN '-1'::integer\n    ELSE 1\nEND)::numeric) * (\nCASE\n    WHEN ((offsetting_account_kind)::text = ANY (ARRAY[('INCOME'::character varying)::text, ('EXPENSE'::character varying)::text])) THEN '-1'::integer\n    ELSE 1\nEND)::numeric)", stored: true
    t.decimal "exchange_rate", precision: 28, scale: 12, comment: "DATEV Kurs (record field 4); only present for foreign-currency bookings"
    t.uuid "bedi_guid", comment: "DATEV Beleglink BEDI GUID (record field 20): reference to the document image in DATEV Unternehmen online"
    t.string "origin_indicator", comment: "DATEV Herkunft-Kz (HK), e.g. SV (batch processing) or RE (accounting)"
    t.jsonb "beleginfo", default: [], null: false, comment: "DATEV Beleginfo (record fields 21-36) as [{num,key,value}]; num = slot, key = Art, value = Inhalt"
    t.jsonb "zusatzinformation", default: [], null: false, comment: "DATEV Zusatzinformation (record fields 48-87) as [{num,key,value}]; num = slot, key = Art, value = Inhalt"
    t.jsonb "other_datev_columns", default: {}, null: false, comment: "DTVF record fields with a value but no dedicated column (e.g. raw Beleglink, BU-Schlüssel)"
    t.string "source_file", comment: "File of the DTVF import that inserted or last genuinely changed this row"
    t.string "secondary_cost_center_number", comment: "Manually maintained secondary cost center; not from DATEV"
    t.string "sub_cost_center_number", comment: "Manually maintained sub cost center; not from DATEV"
    t.boolean "is_unit_budget", comment: "Flag to override automatic logic if a booking belongs to the budget of a unit"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.text "comment", default: "", null: false
    t.text "user_comment", default: "", null: false, comment: "Comment visible for users"
    t.index ["account_number"], name: "index_datev_bookings_on_account_number"
    t.index ["bedi_guid"], name: "index_datev_bookings_on_bedi_guid"
    t.index ["beleginfo"], name: "index_datev_bookings_on_beleginfo", opclass: :jsonb_path_ops, using: :gin
    t.index ["booking_date"], name: "index_datev_bookings_on_booking_date"
    t.index ["buchungs_guid"], name: "index_datev_bookings_on_buchungs_guid", unique: true
    t.index ["cost_center_number", "sub_cost_center_number"], name: "index_datev_bookings_on_cost_center_and_sub_cost_center"
    t.index ["cost_center_number"], name: "index_datev_bookings_on_cost_center_number"
    t.index ["datev_booking_batch_id"], name: "index_datev_bookings_on_datev_booking_batch_id"
    t.index ["offsetting_account_number"], name: "index_datev_bookings_on_offsetting_account_number"
    t.index ["secondary_cost_center_number"], name: "index_datev_bookings_on_secondary_cost_center_number"
    t.index ["sphere_number"], name: "index_datev_bookings_on_sphere_number"
    t.index ["zusatzinformation"], name: "index_datev_bookings_on_zusatzinformation", opclass: :jsonb_path_ops, using: :gin
    t.check_constraint "account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text])", name: "chk_datev_booking_account_kind"
    t.check_constraint "debit_credit::text = ANY (ARRAY['D'::character varying::text, 'C'::character varying::text])", name: "chk_datev_booking_debit_credit"
    t.check_constraint "offsetting_account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text])", name: "chk_datev_booking_offsetting_account_kind"
  end

  create_table "delayed_jobs", id: :serial, force: :cascade do |t|
    t.integer "priority", default: 0
    t.integer "attempts", default: 0
    t.text "handler"
    t.text "last_error"
    t.datetime "run_at", precision: nil
    t.datetime "locked_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.string "locked_by"
    t.string "queue"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "delayed_workers", force: :cascade do |t|
    t.string "name"
    t.string "version"
    t.datetime "last_heartbeat_at", precision: nil
    t.string "host_name"
    t.string "label"
  end

  create_table "event_answers", id: :serial, force: :cascade do |t|
    t.integer "participation_id", null: false
    t.integer "question_id", null: false
    t.string "answer"
    t.index ["participation_id", "question_id"], name: "index_event_answers_on_participation_id_and_question_id", unique: true
  end

  create_table "event_applications", id: :serial, force: :cascade do |t|
    t.integer "priority_1_id", null: false
    t.integer "priority_2_id"
    t.integer "priority_3_id"
    t.boolean "approved", default: false, null: false
    t.boolean "rejected", default: false, null: false
    t.boolean "waiting_list", default: false, null: false
    t.text "waiting_list_comment"
  end

  create_table "event_attachments", id: :serial, force: :cascade do |t|
    t.integer "event_id", null: false
    t.string "visibility"
    t.index ["event_id"], name: "index_event_attachments_on_event_id"
  end

  create_table "event_dates", id: :serial, force: :cascade do |t|
    t.integer "event_id", null: false
    t.string "label"
    t.datetime "start_at", precision: nil
    t.datetime "finish_at", precision: nil
    t.string "location"
    t.index ["event_id", "start_at"], name: "index_event_dates_on_event_id_and_start_at"
    t.index ["event_id"], name: "index_event_dates_on_event_id"
  end

  create_table "event_invitations", force: :cascade do |t|
    t.string "participation_type", null: false
    t.datetime "declined_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "event_id", null: false
    t.bigint "person_id", null: false
    t.index ["event_id", "person_id"], name: "index_event_invitations_on_event_id_and_person_id", unique: true
    t.index ["event_id"], name: "index_event_invitations_on_event_id"
    t.index ["person_id"], name: "index_event_invitations_on_person_id"
  end

  create_table "event_kind_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at", precision: nil
    t.integer "order"
  end

  create_table "event_kind_category_translations", force: :cascade do |t|
    t.bigint "event_kind_category_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "label"
    t.index ["event_kind_category_id"], name: "index_bef985968be46182fb95e23ef7afbbeaddf1dd11"
    t.index ["locale"], name: "index_event_kind_category_translations_on_locale"
  end

  create_table "event_kind_qualification_kinds", id: :serial, force: :cascade do |t|
    t.integer "event_kind_id", null: false
    t.integer "qualification_kind_id", null: false
    t.string "category", null: false
    t.string "role", null: false
    t.integer "grouping"
    t.string "validity", default: "valid_or_expired", null: false
    t.index ["category"], name: "index_event_kind_qualification_kinds_on_category"
    t.index ["role"], name: "index_event_kind_qualification_kinds_on_role"
  end

  create_table "event_kind_translations", force: :cascade do |t|
    t.integer "event_kind_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "label", null: false
    t.string "short_name"
    t.text "general_information"
    t.text "application_conditions"
    t.index ["event_kind_id"], name: "index_event_kind_translations_on_event_kind_id"
    t.index ["locale"], name: "index_event_kind_translations_on_locale"
  end

  create_table "event_kinds", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.datetime "deleted_at", precision: nil
    t.integer "minimum_age"
    t.integer "kind_category_id"
  end

  create_table "event_participations", id: :serial, force: :cascade do |t|
    t.integer "event_id", null: false
    t.integer "person_id", null: false
    t.text "additional_information"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "active", default: false, null: false
    t.integer "application_id"
    t.boolean "qualified"
    t.index ["application_id"], name: "index_event_participations_on_application_id"
    t.index ["event_id", "person_id"], name: "index_event_participations_on_event_id_and_person_id", unique: true
    t.index ["event_id"], name: "index_event_participations_on_event_id"
    t.index ["person_id"], name: "index_event_participations_on_person_id"
  end

  create_table "event_question_translations", force: :cascade do |t|
    t.integer "event_question_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "question"
    t.string "choices"
    t.index ["event_question_id"], name: "index_event_question_translations_on_event_question_id"
    t.index ["locale"], name: "index_event_question_translations_on_locale"
  end

  create_table "event_questions", id: :serial, force: :cascade do |t|
    t.integer "event_id"
    t.boolean "multiple_choices", default: false, null: false
    t.boolean "admin", default: false, null: false
    t.string "disclosure"
    t.string "type", null: false
    t.integer "derived_from_question_id"
    t.string "event_type"
    t.index ["derived_from_question_id"], name: "index_event_questions_on_derived_from_question_id"
    t.index ["event_id"], name: "index_event_questions_on_event_id"
  end

  create_table "event_role_type_orders", force: :cascade do |t|
    t.string "name"
    t.integer "order_weight"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "event_roles", id: :serial, force: :cascade do |t|
    t.string "type", null: false
    t.integer "participation_id", null: false
    t.string "label"
    t.index ["participation_id"], name: "index_event_roles_on_participation_id"
    t.index ["type"], name: "index_event_roles_on_type"
  end

  create_table "event_translations", force: :cascade do |t|
    t.integer "event_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.text "description"
    t.text "application_conditions"
    t.string "signature_confirmation_text"
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, COALESCE((name)::text, ''::text))", stored: true
    t.index ["event_id"], name: "index_event_translations_on_event_id"
    t.index ["locale"], name: "index_event_translations_on_locale"
    t.index ["search_column"], name: "event_translations_search_column_gin_idx", using: :gin
  end

  create_table "events", id: :serial, force: :cascade do |t|
    t.string "type"
    t.string "number"
    t.string "motto"
    t.string "cost"
    t.integer "maximum_participants"
    t.integer "contact_id"
    t.text "location"
    t.date "application_opening_at"
    t.date "application_closing_at"
    t.integer "kind_id"
    t.string "state", limit: 60
    t.boolean "priorization", default: false, null: false
    t.boolean "requires_approval", default: false, null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "participant_count", default: 0
    t.integer "application_contact_id"
    t.boolean "external_applications", default: false
    t.integer "applicant_count", default: 0
    t.integer "teamer_count", default: 0
    t.boolean "signature"
    t.boolean "signature_confirmation"
    t.integer "creator_id"
    t.integer "updater_id"
    t.boolean "applications_cancelable", default: false, null: false
    t.text "required_contact_attrs"
    t.text "hidden_contact_attrs"
    t.boolean "display_booking_info", default: true, null: false
    t.boolean "participations_visible", default: false, null: false
    t.boolean "waiting_list", default: true, null: false
    t.boolean "globally_visible"
    t.string "shared_access_token"
    t.boolean "notify_contact_on_participations", default: false, null: false
    t.decimal "training_days", precision: 5, scale: 2
    t.integer "minimum_participants"
    t.boolean "automatic_assignment", default: false, null: false
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, COALESCE((number)::text, ''::text))", stored: true
    t.index ["kind_id"], name: "index_events_on_kind_id"
    t.index ["search_column"], name: "events_search_column_gin_idx", using: :gin
    t.index ["shared_access_token"], name: "index_events_on_shared_access_token"
  end

  create_table "events_groups", id: false, force: :cascade do |t|
    t.integer "event_id"
    t.integer "group_id"
    t.index ["event_id", "group_id"], name: "index_events_groups_on_event_id_and_group_id", unique: true
  end

  create_table "family_members", force: :cascade do |t|
    t.bigint "person_id", null: false
    t.string "kind", null: false
    t.bigint "other_id", null: false
    t.string "family_key", null: false
    t.string "label", comment: "Own name of the relation (what other is for person); empty: the kind's label"
    t.jsonb "additional_info", default: {}, null: false
    t.index ["family_key"], name: "index_family_members_on_family_key"
    t.index ["other_id"], name: "index_family_members_on_other_id"
    t.index ["person_id", "other_id"], name: "index_family_members_on_person_id_and_other_id", unique: true
    t.index ["person_id"], name: "index_family_members_on_person_id"
  end

  create_table "group_translations", force: :cascade do |t|
    t.integer "group_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "privacy_policy_title"
    t.string "custom_self_registration_title"
    t.index ["group_id"], name: "index_group_translations_on_group_id"
    t.index ["locale"], name: "index_group_translations_on_locale"
  end

  create_table "group_type_orders", force: :cascade do |t|
    t.string "name"
    t.integer "order_weight"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "groups", id: :serial, force: :cascade do |t|
    t.integer "parent_id"
    t.integer "lft"
    t.integer "rgt"
    t.string "name"
    t.string "short_name", limit: 31
    t.string "type", null: false
    t.string "email"
    t.integer "zip_code"
    t.string "town"
    t.string "country"
    t.integer "contact_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.datetime "deleted_at", precision: nil
    t.integer "layer_group_id"
    t.integer "creator_id"
    t.integer "updater_id"
    t.integer "deleter_id"
    t.boolean "require_person_add_requests", default: false, null: false
    t.text "description"
    t.datetime "archived_at", precision: nil
    t.string "self_registration_role_type"
    t.string "self_registration_notification_email"
    t.string "privacy_policy"
    t.string "nextcloud_url"
    t.boolean "main_self_registration_group", default: false, null: false
    t.string "encrypted_text_message_username"
    t.string "encrypted_text_message_password"
    t.string "text_message_provider", default: "aspsms", null: false
    t.string "text_message_originator"
    t.string "letter_address_position", default: "left", null: false
    t.boolean "self_registration_require_adult_consent", default: false, null: false
    t.string "street"
    t.string "housenumber", limit: 20
    t.string "address_care_of"
    t.string "postbox"
    t.jsonb "additional_info", default: {}
    t.boolean "is_wsjrdp", default: true, null: false
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, ((((((((((((((COALESCE((name)::text, ''::text) || ' '::text) || COALESCE((short_name)::text, ''::text)) || ' '::text) || COALESCE((email)::text, ''::text)) || ' '::text) || COALESCE((street)::text, ''::text)) || ' '::text) || COALESCE((housenumber)::text, ''::text)) || ' '::text) || COALESCE((zip_code)::text, ''::text)) || ' '::text) || COALESCE((town)::text, ''::text)) || ' '::text) || COALESCE((country)::text, ''::text)))", stored: true
    t.index ["layer_group_id"], name: "index_groups_on_layer_group_id"
    t.index ["lft", "rgt"], name: "index_groups_on_lft_and_rgt"
    t.index ["parent_id"], name: "index_groups_on_parent_id"
    t.index ["search_column"], name: "groups_search_column_gin_idx", using: :gin
    t.index ["type"], name: "index_groups_on_type"
  end

  create_table "help_text_translations", force: :cascade do |t|
    t.integer "help_text_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["help_text_id"], name: "index_help_text_translations_on_help_text_id"
    t.index ["locale"], name: "index_help_text_translations_on_locale"
  end

  create_table "help_texts", id: :serial, force: :cascade do |t|
    t.string "controller", limit: 100, null: false
    t.string "model", limit: 100
    t.string "kind", limit: 100, null: false
    t.string "name", limit: 100, null: false
    t.index ["controller", "model", "kind", "name"], name: "index_help_texts_fields", unique: true
  end

  create_table "hitobito_log_entries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category", null: false
    t.integer "level", null: false
    t.text "message", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.json "payload"
    t.index ["category", "level", "subject_id", "subject_type", "message"], name: "index_hitobito_log_entries_on_multiple_columns"
    t.index ["level"], name: "index_hitobito_log_entries_on_level"
    t.index ["subject_type", "subject_id"], name: "index_hitobito_log_entries_on_subject"
  end

  create_table "invoice_articles", id: :serial, force: :cascade do |t|
    t.string "number"
    t.string "name", null: false
    t.text "description"
    t.string "category"
    t.decimal "unit_cost", precision: 12, scale: 2
    t.decimal "vat_rate", precision: 5, scale: 2
    t.string "cost_center"
    t.string "account"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "group_id", null: false
    t.index ["number", "group_id"], name: "index_invoice_articles_on_number_and_group_id", unique: true
  end

  create_table "invoice_configs", id: :serial, force: :cascade do |t|
    t.integer "sequence_number", default: 1, null: false
    t.integer "due_days", default: 30, null: false
    t.integer "group_id", null: false
    t.text "address"
    t.text "payment_information"
    t.string "account_number"
    t.string "iban"
    t.string "payment_slip", default: "qr", null: false
    t.text "beneficiary"
    t.text "payee"
    t.string "participant_number"
    t.string "email"
    t.string "vat_number"
    t.string "currency", default: "CHF", null: false
    t.integer "donation_calculation_year_amount"
    t.integer "donation_increase_percentage"
    t.string "sender_name"
    t.string "logo_position", default: "disabled", null: false
    t.integer "reference_prefix"
    t.index ["group_id"], name: "index_invoice_configs_on_group_id"
  end

  create_table "invoice_items", id: :serial, force: :cascade do |t|
    t.integer "invoice_id", null: false
    t.string "name", null: false
    t.text "description"
    t.decimal "vat_rate", precision: 5, scale: 2
    t.decimal "unit_cost", precision: 12, scale: 2, null: false
    t.integer "count", default: 1, null: false
    t.string "cost_center"
    t.string "account"
    t.string "type", default: "InvoiceItem", null: false
    t.decimal "cost", precision: 12, scale: 2
    t.text "dynamic_cost_parameters"
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, ((((COALESCE((name)::text, ''::text) || ' '::text) || COALESCE((account)::text, ''::text)) || ' '::text) || COALESCE((cost_center)::text, ''::text)))", stored: true
    t.index ["invoice_id"], name: "index_invoice_items_on_invoice_id"
    t.index ["search_column"], name: "invoice_items_search_column_gin_idx", using: :gin
  end

  create_table "invoice_lists", force: :cascade do |t|
    t.string "receiver_type"
    t.bigint "receiver_id"
    t.bigint "group_id"
    t.bigint "creator_id"
    t.string "title", null: false
    t.decimal "amount_total", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "amount_paid", precision: 15, scale: 2, default: "0.0", null: false
    t.integer "recipients_total", default: 0, null: false
    t.integer "recipients_paid", default: 0, null: false
    t.integer "recipients_processed", default: 0, null: false
    t.text "invalid_recipient_ids"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "recipient_ids"
    t.index ["creator_id"], name: "index_invoice_lists_on_creator_id"
    t.index ["group_id"], name: "index_invoice_lists_on_group_id"
    t.index ["receiver_type", "receiver_id"], name: "index_invoice_lists_on_receiver_type_and_receiver_id"
  end

  create_table "invoices", id: :serial, force: :cascade do |t|
    t.string "title", null: false
    t.string "sequence_number", null: false
    t.string "state", default: "draft", null: false
    t.string "esr_number", null: false
    t.text "description"
    t.string "recipient_email"
    t.text "recipient_address"
    t.date "sent_at"
    t.date "due_at"
    t.integer "group_id", null: false
    t.integer "recipient_id"
    t.decimal "total", precision: 12, scale: 2
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "account_number"
    t.text "address"
    t.date "issued_at"
    t.string "iban"
    t.text "payment_purpose"
    t.text "payment_information"
    t.string "payment_slip", default: "ch_es", null: false
    t.text "beneficiary"
    t.text "payee"
    t.string "participant_number"
    t.integer "creator_id"
    t.string "vat_number"
    t.string "currency", default: "CHF", null: false
    t.bigint "invoice_list_id"
    t.string "reference", null: false
    t.boolean "hide_total", default: false, null: false
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, ((((COALESCE((title)::text, ''::text) || ' '::text) || COALESCE((reference)::text, ''::text)) || ' '::text) || COALESCE((sequence_number)::text, ''::text)))", stored: true
    t.index ["esr_number"], name: "index_invoices_on_esr_number"
    t.index ["group_id"], name: "index_invoices_on_group_id"
    t.index ["invoice_list_id"], name: "index_invoices_on_invoice_list_id"
    t.index ["recipient_id"], name: "index_invoices_on_recipient_id"
    t.index ["search_column"], name: "invoices_search_column_gin_idx", using: :gin
    t.index ["sequence_number"], name: "index_invoices_on_sequence_number"
  end

  create_table "label_format_translations", force: :cascade do |t|
    t.integer "label_format_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.index ["label_format_id"], name: "index_label_format_translations_on_label_format_id"
    t.index ["locale"], name: "index_label_format_translations_on_locale"
  end

  create_table "label_formats", id: :serial, force: :cascade do |t|
    t.string "page_size", default: "A4", null: false
    t.boolean "landscape", default: false, null: false
    t.float "font_size", default: 11.0, null: false
    t.float "width", null: false
    t.float "height", null: false
    t.integer "count_horizontal", null: false
    t.integer "count_vertical", null: false
    t.float "padding_top", null: false
    t.float "padding_left", null: false
    t.integer "person_id"
    t.boolean "nickname", default: false, null: false
    t.string "pp_post", limit: 23
  end

  create_table "locations", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.string "canton", limit: 2, null: false
    t.string "zip_code", null: false
    t.index ["zip_code", "canton", "name"], name: "index_locations_on_zip_code_and_canton_and_name", unique: true
  end

  create_table "mail_logs", id: :serial, force: :cascade do |t|
    t.string "mail_from"
    t.string "mail_hash"
    t.integer "status", default: 0
    t.string "mailing_list_name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "message_id"
    t.index ["mail_hash"], name: "index_mail_logs_on_mail_hash"
    t.index ["message_id"], name: "index_mail_logs_on_message_id"
  end

  create_table "mailing_lists", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.integer "group_id", null: false
    t.text "description"
    t.string "publisher"
    t.string "mail_name"
    t.string "additional_sender"
    t.boolean "subscribers_may_post", default: false, null: false
    t.boolean "anyone_may_post", default: false, null: false
    t.string "preferred_labels"
    t.boolean "delivery_report", default: false, null: false
    t.boolean "main_email", default: false
    t.string "mailchimp_api_key"
    t.string "mailchimp_list_id"
    t.boolean "mailchimp_syncing", default: false
    t.datetime "mailchimp_last_synced_at", precision: nil
    t.text "mailchimp_result"
    t.boolean "mailchimp_include_additional_emails", default: false
    t.text "filter_chain"
    t.string "subscribable_for", default: "nobody", null: false
    t.string "subscribable_mode"
    t.text "mailchimp_forgotten_emails"
    t.index ["group_id"], name: "index_mailing_lists_on_group_id"
  end

  create_table "message_recipients", force: :cascade do |t|
    t.bigint "message_id", null: false
    t.bigint "person_id"
    t.string "phone_number"
    t.string "email"
    t.text "address"
    t.datetime "created_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.text "error"
    t.bigint "invoice_id"
    t.string "state"
    t.string "salutation", default: ""
    t.index ["invoice_id"], name: "index_message_recipients_on_invoice_id"
    t.index ["message_id"], name: "index_message_recipients_on_message_id"
    t.index ["person_id", "message_id", "address"], name: "index_message_recipients_on_person_message_address", unique: true
    t.index ["person_id", "message_id", "email"], name: "index_message_recipients_on_person_message_email", unique: true
    t.index ["person_id", "message_id", "phone_number"], name: "index_message_recipients_on_person_message_phone_number", unique: true
    t.index ["person_id"], name: "index_message_recipients_on_person_id"
  end

  create_table "message_templates", force: :cascade do |t|
    t.string "templated_type"
    t.bigint "templated_id"
    t.string "title", null: false
    t.text "body"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["templated_type", "templated_id"], name: "index_message_templates_on_templated"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "mailing_list_id"
    t.bigint "sender_id"
    t.string "type", null: false
    t.string "subject", limit: 998
    t.string "state", default: "draft"
    t.integer "recipient_count", default: 0
    t.integer "success_count", default: 0
    t.integer "failed_count", default: 0
    t.datetime "sent_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "invoice_attributes"
    t.bigint "invoice_list_id"
    t.text "text"
    t.string "salutation"
    t.string "pp_post"
    t.string "shipping_method", default: "own"
    t.boolean "send_to_households", default: false, null: false
    t.boolean "donation_confirmation", default: false, null: false
    t.text "raw_source"
    t.string "date_location_text"
    t.string "uid"
    t.integer "bounce_parent_id"
    t.index ["invoice_list_id"], name: "index_messages_on_invoice_list_id"
    t.index ["mailing_list_id"], name: "index_messages_on_mailing_list_id"
    t.index ["sender_id"], name: "index_messages_on_sender_id"
  end

  create_table "moss_bank_transactions", comment: "Movements of the Moss wallet (API /v1/bank-transactions); their sum is the balance", force: :cascade do |t|
    t.uuid "moss_bank_transaction_uuid", null: false, comment: "API field `id`"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.uuid "moss_bank_account_uuid", comment: "API field `bankAccountId`"
    t.bigint "fin_account_id", comment: "The wallet, found by moss_bank_account_uuid"
    t.string "bank_transaction_type", null: false, comment: "API field `transactionType`: CARD, PAYOUT, TOP_UP, WITHDRAWAL, REPAYMENT"
    t.decimal "signed_base_amount", precision: 20, scale: 3, null: false, comment: "API field `amount.amount`, fees included; negative = the wallet paid"
    t.virtual "base_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_base_amount)", stored: true
    t.virtual "debit_credit", type: :string, as: "\nCASE\n    WHEN (signed_base_amount > (0)::numeric) THEN 'C'::text\n    ELSE 'D'::text\nEND", stored: true
    t.string "base_currency", default: "EUR", null: false, comment: "API field `amount.currency`"
    t.decimal "fees_base_amount", precision: 20, scale: 3, default: "0.0", null: false, comment: "Sum of the fees inside signed_base_amount; negative = the wallet paid"
    t.date "booking_date", null: false, comment: "API field `bookingDate`"
    t.date "value_date", comment: "API field `valueDate`"
    t.string "counterparty", comment: "API field `counterparty`"
    t.string "purpose", comment: "API field `purpose`"
    t.bigint "moss_transaction_id", comment: "The Moss transaction this movement pays; NULL while none is found"
    t.jsonb "moss_transaction_link_meta", default: {}, null: false, comment: "Provenance of moss_transaction_id (doc/fin/recon_linking.md)"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "API fields without a column, by their API path"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["booking_date"], name: "index_moss_bank_transactions_on_booking_date"
    t.index ["fin_account_id"], name: "index_moss_bank_transactions_on_fin_account_id"
    t.index ["moss_bank_transaction_uuid"], name: "index_moss_bank_transactions_on_moss_bank_transaction_uuid", unique: true
    t.index ["moss_transaction_id"], name: "index_moss_bank_transactions_on_moss_transaction_id"
    t.check_constraint "base_currency::text = 'EUR'::text", name: "chk_moss_bank_transactions_base_currency"
  end

  create_table "moss_bookings", comment: "L3: one row per split -- the grain DATEV books at", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.bigint "moss_transaction_id", null: false, comment: "FK moss_transactions (ON DELETE CASCADE)"
    t.bigint "moss_expense_id", null: false, comment: "FK moss_expenses (ON DELETE CASCADE); never NULL"
    t.decimal "signed_base_amount", precision: 20, scale: 3, null: false, comment: "CSV Home Amount (card export) / CSV Amount (balance + reimbursement exports)"
    t.virtual "base_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_base_amount)", stored: true
    t.decimal "signed_transaction_amount", precision: 20, scale: 3, comment: "CSV Original Amount (card + balance exports) / CSV Amount in Original Currency (reimbursement export)"
    t.virtual "transaction_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_transaction_amount)", stored: true
    t.virtual "debit_credit", type: :string, as: "\nCASE\n    WHEN (signed_base_amount > (0)::numeric) THEN 'C'::text\n    ELSE 'D'::text\nEND", stored: true
    t.string "account_number", comment: "CSV Account Number (card export) / CSV Expense Account (reimbursement export) / CSV Expense Account - Number (invoice export)"
    t.string "account_kind", comment: "Kontenart, derived from the number"
    t.virtual "account_type", type: :string, as: "\nCASE\n    WHEN (account_kind IS NULL) THEN NULL::text\n    WHEN ((account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.string "cost_center_number", comment: "CSV Cost Center - Number (card + invoice exports) / CSV Cost Center - Name (reimbursement export)"
    t.string "sphere_number", comment: "CSV Cost Carrier - Number (card, reimbursement and invoice exports)"
    t.string "distribution_combination", comment: "CSV Distribution combination (card, reimbursement and invoice exports)"
    t.string "booking_posting_text", default: "", null: false, comment: "CSV Note (card export) / CSV Expense Description (reimbursement export) / CSV Booking Text (invoice export)"
    t.bigint "expense_datev_booking_id", comment: "datev_bookings: the expense booking (Sachkonto -> creditor)"
    t.jsonb "expense_datev_booking_link_meta", default: {}, null: false, comment: "Provenance of expense_datev_booking_id (doc/fin/recon_linking.md)"
    t.bigint "contribution_subject_id", comment: "Person whose CONTRIBUTION (Beitrag) this booking concerns"
    t.string "contribution_subject_type", comment: "Polymorphic type of contribution_subject (Person)"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Raw Moss fields without a column, keyed by CSV header"
    t.string "source_file", comment: "The CSV file the row was last imported from"
    t.text "comment", default: "", null: false, comment: "App-side free text"
    t.jsonb "additional_info", default: {}, null: false, comment: "App-side annotations"
    t.integer "sub_row_number", null: false, comment: "CSV Sub-row Number of the defining export: split within the card transaction (card export) / within the expense (reimbursement export), line within the invoice (invoice export), 1 for a top-up"
    t.jsonb "contribution_subject_link_meta", default: {}, null: false
    t.uuid "moss_line_uuid", comment: "API field `lines.id`; Moss can replace it, so it is not a key"
    t.string "expense_subtype", comment: "API field `lines.expenseSubType`"
    t.string "transaction_currency", comment: "API field `lines.amount.currency`: the currency of signed_transaction_amount"
    t.decimal "valuation_base_amount", precision: 20, scale: 3, comment: "API field `lines.homeAmount.amount`, negative = expense; for a foreign invoice the value before the payment"
    t.decimal "gross_percentage", precision: 7, scale: 2, comment: "API field `lines.grossPercentage`: the share of the booking in its expense"
    t.datetime "moss_created_at", comment: "API field `lines.createTime`; new when Moss replaces the line"
    t.datetime "moss_updated_at", comment: "API field `lines.updateTime`"
    t.jsonb "dimension_items", default: {}, null: false, comment: "API field `lines.dimensions` without cost center and sphere: {moss_dimension_uuid: moss_dimension_item_uuid}"
    t.index ["account_number"], name: "index_moss_bookings_account_number"
    t.index ["base_amount"], name: "index_moss_bookings_base_amount"
    t.index ["contribution_subject_type", "contribution_subject_id"], name: "index_moss_bookings_contribution_subject"
    t.index ["expense_datev_booking_id"], name: "index_moss_bookings_expense_datev"
    t.index ["moss_expense_id"], name: "index_moss_bookings_expense"
    t.index ["moss_transaction_id"], name: "index_moss_bookings_transaction"
    t.check_constraint "account_kind IS NULL OR (account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text]))", name: "chk_moss_bookings_account_kind"
    t.check_constraint "jsonb_typeof(dimension_items) = 'object'::text", name: "chk_moss_bookings_dimension_items"
    t.unique_constraint ["moss_expense_id", "sub_row_number"], deferrable: :deferred, name: "unq_moss_bookings_expense_sub_row"
  end

  create_table "moss_departments", comment: "Moss departments (API /v1/departments)", force: :cascade do |t|
    t.uuid "moss_department_uuid", null: false, comment: "Moss department id (API field `id`)"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.uuid "owner_uuid", comment: "Moss user owning the department (API field `ownerId`)"
    t.string "name", comment: "API field `name`"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row; the only field edited here"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "moss_status", comment: "DELETED for a department Moss does not list (any more); Moss sends no status"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.index ["moss_department_uuid"], name: "index_moss_departments_on_moss_department_uuid", unique: true
    t.index ["owner_uuid"], name: "index_moss_departments_on_owner_uuid"
  end

  create_table "moss_dimension_items", comment: "Items of the Moss dimensions (API /v1/dimensions/{id}/items)", force: :cascade do |t|
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "Sources: API (`organisationId`)"
    t.uuid "moss_dimension_item_uuid", null: false, comment: "Moss item id. Sources: API (`id`)"
    t.uuid "moss_dimension_uuid", null: false, comment: "Moss dimension of the item. Sources: API (`dimensionId`)"
    t.string "code", comment: "Code as Moss has it. Sources: API (`code`), CSV"
    t.string "name", comment: "Sources: API (`name`), CSV"
    t.string "moss_status", comment: "Status as Moss sends it: ACTIVE, DEACTIVATED, DELETED, ... Sources: API, CSV"
    t.string "manager_name", comment: "Manager of the item. Sources: CSV"
    t.bigint "manager_person_id", comment: "Hitobito person managing the item. Sources: Hitobito"
    t.uuid "manager_moss_user_uuid", comment: "Moss user whose field \"Verwaltet Kostenstelle\" or \"Verwaltet Sphäre\" names the item. Sources: none yet"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.datetime "moss_created_at", comment: "Sources: API (`createTime`)"
    t.datetime "moss_updated_at", comment: "Sources: API (`updateTime`)"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_moss_dimension_items_on_code"
    t.index ["manager_person_id"], name: "index_moss_dimension_items_on_manager_person_id"
    t.index ["moss_dimension_item_uuid"], name: "index_moss_dimension_items_on_moss_dimension_item_uuid", unique: true
    t.index ["moss_dimension_uuid", "code"], name: "index_moss_dimension_items_on_moss_dimension_uuid_and_code"
  end

  create_table "moss_dimensions", comment: "Moss dimensions (API /v1/dimensions)", force: :cascade do |t|
    t.uuid "moss_dimension_uuid", null: false, comment: "Moss dimension id (API field `id`); fixed for cost centers and cost carriers"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.string "name", comment: "API field `name`"
    t.string "erp_name", comment: "API field `erpName`"
    t.string "erp_id", comment: "API field `erpId`"
    t.string "moss_status", comment: "API field `status`: ACTIVE, DELETED, ..."
    t.string "number_model", comment: "Model of the Hitobito numbers the items own (WsjrdpCostCenter, WsjrdpSphere); NULL = none; set by an admin"
    t.datetime "moss_created_at", comment: "API field `createTime`"
    t.datetime "moss_updated_at", comment: "API field `updateTime`"
    t.datetime "moss_deleted_at", comment: "API field `deleteTime`"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row; the only field edited here"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.string "name_override", comment: "Name in Hitobito, replaces the Moss name unless blank. Sources: Hitobito"
    t.virtual "effective_name", type: :string, comment: "Generated: name_override unless blank, else name", as: "COALESCE(NULLIF(btrim((name_override)::text), ''::text), (name)::text)", stored: true
    t.index ["moss_dimension_uuid"], name: "index_moss_dimensions_on_moss_dimension_uuid", unique: true
    t.index ["number_model"], name: "index_moss_dimensions_on_number_model", unique: true, where: "(number_model IS NOT NULL)"
  end

  create_table "moss_expense_accounts", comment: "Moss expense accounts (API /v1/expense-accounts)", force: :cascade do |t|
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "Sources: API (`organisationId`)"
    t.uuid "moss_expense_account_uuid", null: false, comment: "Moss expense account id. Sources: API (`id`)"
    t.string "code", comment: "Code as Moss has it. Sources: API (`code`), CSV"
    t.string "name", comment: "Sources: API (`name`), CSV"
    t.string "moss_status", comment: "Status as Moss sends it: ACTIVE, DEACTIVATED, DELETED, ... Sources: API, CSV"
    t.string "category", comment: "Category, e.g. OTHER or TRAVEL_AND_TRANSPORTATION. Sources: CSV, MCP"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.datetime "moss_created_at", comment: "Sources: API (`createTime`)"
    t.datetime "moss_updated_at", comment: "Sources: API (`updateTime`)"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_moss_expense_accounts_on_code"
    t.index ["moss_expense_account_uuid"], name: "index_moss_expense_accounts_on_moss_expense_account_uuid", unique: true
  end

  create_table "moss_expenses", comment: "L2: one row per expense of a reimbursement (N); one SHELL row for a card payment, invoice or top-up", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.bigint "moss_transaction_id", null: false, comment: "FK moss_transactions (ON DELETE CASCADE)"
    t.string "type", null: false, comment: "STI: MossCardTransactionExpense | MossInvoiceExpense | MossReimbursementExpense | MossTopUpExpense"
    t.uuid "moss_expense_uuid", comment: "CSV Unique Expense ID (reimbursement export), NULL while only the API knows the expense; card, invoice and top-up shells: the transaction's moss_object_uuid"
    t.integer "expense_number", default: 1, null: false, comment: "CSV Sub-row Number (balance export, reimbursements), else 1"
    t.decimal "signed_expense_base_amount", precision: 20, scale: 3, null: false, comment: "CSV Amount (balance export, reimbursements) / the transaction total (card, invoice, top-up)"
    t.virtual "expense_base_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_expense_base_amount)", stored: true
    t.decimal "signed_expense_transaction_amount", precision: 20, scale: 3, comment: "CSV Original Amount (balance export, reimbursements) / the transaction total in the transaction currency"
    t.virtual "expense_transaction_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_expense_transaction_amount)", stored: true
    t.string "expense_posting_text", comment: "CSV Parent Booking Text (reimbursement export)"
    t.string "expense_name", comment: "CSV Expense Name (reimbursement export)"
    t.string "moss_expense_type", comment: "CSV Expense type (reimbursement export)"
    t.date "purchased_on", comment: "CSV Purchased On (reimbursement export)"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Raw Moss fields without a column, keyed by CSV header"
    t.string "source_file", comment: "The CSV file the row was last imported from"
    t.text "comment", default: "", null: false, comment: "App-side free text"
    t.jsonb "additional_info", default: {}, null: false, comment: "App-side annotations"
    t.boolean "self_issued_receipt", comment: "API field `lines.expenseMetadata.selfIssuedReceipt` (reimbursements)"
    t.index ["moss_expense_uuid"], name: "index_moss_expenses_expense_uuid", unique: true
    t.index ["moss_transaction_id"], name: "index_moss_expenses_transaction"
    t.index ["type"], name: "index_moss_expenses_type"
    t.unique_constraint ["moss_transaction_id", "expense_number"], deferrable: :deferred, name: "unq_moss_expenses_transaction_expense_number"
  end

  create_table "moss_fees", comment: "Fees of Moss: one row for each fee of a card payment or a payout", force: :cascade do |t|
    t.bigint "moss_transaction_id", comment: "NULL while the bank transaction has no Moss transaction"
    t.bigint "moss_bank_transaction_id", comment: "NULL while only the Moss expense is known"
    t.string "fee_type", null: false, comment: "API field `fees.feeType` or `lines.expenseType`: FX_FEE, PAYMENT_FEE"
    t.decimal "signed_base_amount", precision: 20, scale: 3, null: false, comment: "API field `fees.amount.amount`; negative = the wallet paid"
    t.virtual "base_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_base_amount)", stored: true
    t.string "base_currency", default: "EUR", null: false, comment: "API field `fees.amount.currency`"
    t.boolean "included_in_transaction", null: false, comment: "true: part of moss_transactions.signed_total_base_amount (cards); false: on top of it (payouts)"
    t.uuid "moss_bank_fee_uuid", comment: "API field `fees.id` of the bank transaction"
    t.uuid "moss_line_uuid", comment: "API field `lines.id` of the FX_FEE line; Moss can replace it"
    t.string "posting_text", default: "", null: false, comment: "API field `lines.bookingText` of the FX_FEE line"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "API fields without a column, by their API path"
    t.datetime "moss_created_at", comment: "API field `lines.createTime` of the FX_FEE line"
    t.datetime "moss_updated_at", comment: "API field `lines.updateTime` of the FX_FEE line"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moss_bank_fee_uuid"], name: "index_moss_fees_on_moss_bank_fee_uuid", unique: true
    t.index ["moss_bank_transaction_id"], name: "index_moss_fees_on_moss_bank_transaction_id"
    t.index ["moss_line_uuid"], name: "index_moss_fees_on_moss_line_uuid", unique: true
    t.index ["moss_transaction_id"], name: "index_moss_fees_on_moss_transaction_id"
    t.check_constraint "base_currency::text = 'EUR'::text", name: "chk_moss_fees_base_currency"
  end

  create_table "moss_file_links", comment: "Owners of the Moss files (API field `linkedResources`)", force: :cascade do |t|
    t.bigint "moss_file_id", null: false
    t.bigint "moss_transaction_id", null: false
    t.bigint "moss_expense_id", comment: "The expense of a reimbursement; NULL if the file belongs to the whole transaction"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moss_expense_id"], name: "index_moss_file_links_on_moss_expense_id"
    t.index ["moss_file_id", "moss_expense_id"], name: "index_moss_file_links_on_file_and_expense", unique: true, where: "(moss_expense_id IS NOT NULL)"
    t.index ["moss_file_id", "moss_transaction_id"], name: "index_moss_file_links_on_file_and_transaction", unique: true, where: "(moss_expense_id IS NULL)"
    t.index ["moss_transaction_id"], name: "index_moss_file_links_on_moss_transaction_id"
  end

  create_table "moss_files", comment: "Receipts in Moss (API /v1/files), without their contents", force: :cascade do |t|
    t.uuid "moss_file_uuid", null: false, comment: "API field `id`"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.string "name", comment: "API field `name`"
    t.string "original_name", comment: "API field `originalName`"
    t.bigint "size_bytes", comment: "API field `size`"
    t.datetime "moss_created_at", comment: "API field `createTime`"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "API fields without a column, by their API path"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moss_file_uuid"], name: "index_moss_files_on_moss_file_uuid", unique: true
  end

  create_table "moss_payment_terms", comment: "Moss payment terms (API /v1/payment-terms)", force: :cascade do |t|
    t.uuid "moss_payment_term_uuid", null: false, comment: "API field `id`"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.string "description", comment: "API field `description`"
    t.string "code", comment: "API field `code`: the reference in the accounting system"
    t.integer "net_due_days", comment: "API field `netDueDays`"
    t.integer "month_end_advances", comment: "API field `monthEndAdvances`"
    t.string "due_date_calculation_type", comment: "API field `dueDateCalculationType`"
    t.string "moss_status", comment: "API field `status`"
    t.jsonb "lines", default: [], null: false, comment: "API field `lines`: the early-payment discount tiers"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.index ["moss_payment_term_uuid"], name: "index_moss_payment_terms_on_moss_payment_term_uuid", unique: true
  end

  create_table "moss_suppliers", comment: "Moss suppliers (API /v1/suppliers)", force: :cascade do |t|
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "Sources: API (`organisationId`)"
    t.uuid "moss_supplier_uuid", null: false, comment: "Moss supplier id. Sources: API (`id`)"
    t.string "code", comment: "Code as Moss has it. Sources: API (`code`), CSV"
    t.string "name", comment: "Sources: API (`name`), CSV"
    t.string "moss_status", comment: "Status as Moss sends it: ACTIVE, DEACTIVATED, DELETED, ... Sources: API, CSV"
    t.string "supplier_type", comment: "Type, e.g. COMPANY or EMPLOYEE. Sources: CSV"
    t.string "account_holder_name", comment: "Account holder. Sources: CSV"
    t.string "currency", comment: "Default currency. Sources: API (`currency`), CSV"
    t.string "vat_id", comment: "VAT ID. Sources: API (`vatIdNo`), CSV"
    t.string "default_payment_method", comment: "Default payment method, e.g. SEPA. Sources: API, CSV"
    t.string "iban", comment: "Sources: API, CSV, MCP (masked for employees: never written as NULL from there)"
    t.string "bic", comment: "Sources: API, CSV"
    t.string "street", comment: "Sources: API (`address.streetAddress`), CSV"
    t.string "address_second_line", comment: "Sources: API (`address.addressLine2`), CSV"
    t.string "post_code", comment: "Sources: API (`address.postCode`), CSV"
    t.string "city", comment: "Sources: API (`address.city`), CSV"
    t.string "country", comment: "Sources: API (`address.country`), CSV"
    t.string "account_number", comment: "Account number of a GBP/UK supplier. Sources: API, MCP"
    t.string "sort_code", comment: "Sort code of a GBP/UK supplier. Sources: API, MCP"
    t.uuid "default_team_uuid", comment: "Supplier's default team. Sources: API"
    t.uuid "default_expense_account_uuid", comment: "Supplier's default expense account. Sources: API"
    t.uuid "default_cost_center_uuid", comment: "Supplier's default cost center. Sources: API"
    t.uuid "default_cost_carrier_uuid", comment: "Supplier's default cost carrier. Sources: API"
    t.uuid "default_payment_term_uuid", comment: "Supplier's default payment term. Sources: API"
    t.uuid "default_vat_rate_uuid", comment: "Supplier's default vat rate. Sources: API"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.datetime "moss_created_at", comment: "Sources: API (`createTime`)"
    t.datetime "moss_updated_at", comment: "Sources: API (`updateTime`)"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_moss_suppliers_on_code"
    t.index ["default_cost_carrier_uuid"], name: "index_moss_suppliers_on_default_cost_carrier_uuid", where: "(default_cost_carrier_uuid IS NOT NULL)"
    t.index ["default_cost_center_uuid"], name: "index_moss_suppliers_on_default_cost_center_uuid", where: "(default_cost_center_uuid IS NOT NULL)"
    t.index ["default_expense_account_uuid"], name: "index_moss_suppliers_on_default_expense_account_uuid", where: "(default_expense_account_uuid IS NOT NULL)"
    t.index ["default_payment_term_uuid"], name: "index_moss_suppliers_on_default_payment_term_uuid", where: "(default_payment_term_uuid IS NOT NULL)"
    t.index ["default_team_uuid"], name: "index_moss_suppliers_on_default_team_uuid", where: "(default_team_uuid IS NOT NULL)"
    t.index ["default_vat_rate_uuid"], name: "index_moss_suppliers_on_default_vat_rate_uuid", where: "(default_vat_rate_uuid IS NOT NULL)"
    t.index ["moss_supplier_uuid"], name: "index_moss_suppliers_on_moss_supplier_uuid", unique: true
  end

  create_table "moss_tax_rates", comment: "Moss tax rates (API /v1/tax-rates)", force: :cascade do |t|
    t.uuid "moss_tax_rate_uuid", null: false, comment: "API field `id`"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.string "tax_type", comment: "API field `type`: VAT, ..."
    t.string "country", comment: "API field `country` (ISO 3166-1 alpha-2)"
    t.string "name", comment: "API field `name`"
    t.decimal "rate", precision: 9, scale: 4, comment: "API field `rate`, in percent"
    t.string "code", comment: "API field `code`: the tax code in the accounting system"
    t.boolean "reverse_charge", comment: "API field `reverseCharge`"
    t.string "moss_status", comment: "API field `status`: ACTIVE, INACTIVE, ..."
    t.datetime "moss_created_at", comment: "API field `createTime`"
    t.datetime "moss_updated_at", comment: "API field `updateTime`"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.index ["moss_tax_rate_uuid"], name: "index_moss_tax_rates_on_moss_tax_rate_uuid", unique: true
  end

  create_table "moss_teams", comment: "Moss teams (API /v1/teams)", force: :cascade do |t|
    t.uuid "moss_team_uuid", null: false, comment: "Moss team id (API field `id`)"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.uuid "moss_department_uuid", comment: "Moss department of the team (API field `departmentId`)"
    t.uuid "team_lead_uuid", comment: "Moss user leading the team (API field `teamLeadId`)"
    t.string "name", comment: "API field `name`"
    t.string "moss_status", comment: "API field `status`: ACTIVE, ARCHIVED, ..."
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row; the only field edited here"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.uuid "default_cost_center_uuid", comment: "Default cost center set on the team (a moss_dimension_item_uuid). Sources: MCP"
    t.index ["moss_department_uuid"], name: "index_moss_teams_on_moss_department_uuid"
    t.index ["moss_team_uuid"], name: "index_moss_teams_on_moss_team_uuid", unique: true
    t.index ["team_lead_uuid"], name: "index_moss_teams_on_team_lead_uuid"
  end

  create_table "moss_transactions", comment: "L1: one row per Moss transaction (card payment, invoice, reimbursement, top-up)", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "type", null: false, comment: "STI: MossCardTransaction | MossInvoice | MossReimbursement | MossTopUp"
    t.virtual "expense_type", type: :string, as: "\nCASE type\n    WHEN 'MossCardTransaction'::text THEN 'card_transaction'::text\n    WHEN 'MossInvoice'::text THEN 'invoice'::text\n    WHEN 'MossReimbursement'::text THEN 'reimbursement'::text\n    ELSE 'top_up'::text\nEND", stored: true
    t.uuid "moss_transaction_uuid", comment: "First seen CSV Transaction ID (card + balance exports); every id seen is in all_moss_transaction_uuids; NULL for an invoice or reimbursement the wallet has not paid"
    t.string "moss_transaction_state", comment: "CSV Transaction State (card + balance exports)"
    t.string "status", comment: "App-side status"
    t.string "transaction_type", comment: "CSV Transaction Type (card + balance exports)"
    t.date "payment_date", comment: "CSV Payment Date (card + balance exports)"
    t.date "booking_date", comment: "CSV Booking Date (card + balance exports)"
    t.date "first_export_date", comment: "CSV First Export Date (card + balance exports)"
    t.date "last_export_date", comment: "CSV Last Export Date (card + invoice exports)"
    t.date "settlement_date", comment: "CSV Settlement Date (card export)"
    t.date "receipt_date", comment: "CSV Receipt Date (card export)"
    t.date "service_date", comment: "CSV Service Date (card export)"
    t.date "approval_date", comment: "CSV Approval Date (card, reimbursement and invoice exports)"
    t.date "invoice_date", comment: "CSV Invoice Date (invoice export)"
    t.string "invoice_status", comment: "CSV Invoice Status (invoice export)"
    t.date "due_date", comment: "CSV Due Date (invoice export)"
    t.date "delivery_date", comment: "CSV Delivery Date (invoice export)"
    t.date "submitted_date", comment: "CSV Submitted Date (invoice export)"
    t.date "created_in_moss_on", comment: "CSV Creation date (reimbursement export)"
    t.date "submitted_on", comment: "CSV Submitted On (reimbursement export)"
    t.decimal "signed_total_base_amount", precision: 20, scale: 3, null: false, comment: "CSV Total Amount (card export) / sum of CSV Amount (balance export)"
    t.virtual "total_base_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_total_base_amount)", stored: true
    t.decimal "signed_total_transaction_amount", precision: 20, scale: 3, comment: "CSV Total Original Amount (card export) / sum of CSV Original Amount (balance export)"
    t.virtual "total_transaction_amount", type: :decimal, precision: 20, scale: 3, as: "abs(signed_total_transaction_amount)", stored: true
    t.string "currency", comment: "CSV Home Currency (card export) / CSV Currency (balance export)"
    t.string "currency_original", comment: "CSV Original Currency (card + balance exports)"
    t.decimal "exchange_rate", precision: 28, scale: 12, comment: "CSV Conversion Rate (invoice + reimbursement exports)"
    t.decimal "payment_fee", precision: 20, scale: 3, comment: "CSV Payment Fee (balance export)"
    t.decimal "fees_amount", precision: 20, scale: 3, comment: "CSV Fees Amount (card + balance exports)"
    t.decimal "total_amount_excluding_fees", precision: 20, scale: 3, comment: "CSV Transaction Amount Excluding Fees (balance export) / sum of CSV Transaction Amount Excluding Fees (card export)"
    t.decimal "conversion_rate_including_fees", precision: 28, scale: 12, comment: "CSV Conversion Rate Including Fees (card + balance exports)"
    t.string "supplier_account_number", comment: "CSV Supplier Account (card + balance exports)"
    t.string "supplier_account_kind", comment: "Kontenart, derived from the number"
    t.virtual "supplier_account_type", type: :string, as: "\nCASE\n    WHEN (supplier_account_kind IS NULL) THEN NULL::text\n    WHEN ((supplier_account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.string "recipient_iban", comment: "CSV Recipient Account Number (balance export)"
    t.string "recipient_bic", comment: "CSV Recipient Bank Code (balance export)"
    t.string "recipient_name", comment: "Parsed from CSV Reason for Purchase (balance export)"
    t.string "top_up_sender", comment: "CSV Reason for Purchase (balance export, top-ups)"
    t.string "moss_balance_account_number", comment: "CSV Moss Balance Account (card + balance exports)"
    t.string "moss_balance_account_kind", comment: "Kontenart, derived from the number"
    t.virtual "moss_balance_account_type", type: :string, as: "\nCASE\n    WHEN (moss_balance_account_kind IS NULL) THEN NULL::text\n    WHEN ((moss_balance_account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.string "cash_in_transit_account_number", comment: "CSV Cash in Transit Account (card + balance exports)"
    t.string "cash_in_transit_account_kind", comment: "Kontenart, derived from the number"
    t.virtual "cash_in_transit_account_type", type: :string, as: "\nCASE\n    WHEN (cash_in_transit_account_kind IS NULL) THEN NULL::text\n    WHEN ((cash_in_transit_account_kind)::text = ANY (ARRAY[('CREDITOR'::character varying)::text, ('DEBITOR'::character varying)::text])) THEN 'WsjrdpPersonalAccount'::text\n    ELSE 'WsjrdpLedgerAccount'::text\nEND", stored: true
    t.string "merchant_name", comment: "CSV Merchant Name (card export)"
    t.string "merchant_city", comment: "CSV Merchant City (card export)"
    t.string "merchant_country", comment: "CSV Merchant Country (card export)"
    t.string "card_holder_name", comment: "CSV Cardholder (card export)"
    t.string "card_holder_team_name", comment: "CSV Team Name (card export)"
    t.string "card_used", comment: "CSV Card Used (card export)"
    t.string "card_purpose", comment: "CSV Card Purpose (card export)"
    t.string "approver_name", comment: "CSV Approver Name (card, reimbursement and invoice exports)"
    t.string "post_spend_approval_status", comment: "CSV Post Spend Approval Status (card export)"
    t.string "payout_user_name", comment: "CSV Cardholder (balance export, invoices and reimbursements)"
    t.string "payout_team_name", comment: "CSV Team Name (balance export, invoices and reimbursements)"
    t.string "transaction_posting_text", default: "", null: false, comment: "CSV Parent Booking Text (card + invoice exports) / CSV Reimbursement Description (reimbursement export)"
    t.string "payment_reference", comment: "CSV Payment Reference (balance export), house-normalised"
    t.string "transaction_name", comment: "CSV Reimbursement Name (reimbursement export)"
    t.string "invoice_number", comment: "CSV Invoice Number (card + balance exports)"
    t.string "po_number", comment: "CSV PO Number (invoice export)"
    t.string "pr_number", comment: "CSV PR Number (invoice export)"
    t.string "submitted_by", comment: "CSV Submitted By (reimbursement + invoice exports)"
    t.uuid "moss_reimbursement_uuid", comment: "CSV Linked Reimbursement ID (balance export) = the reimbursement export's Unique Reimbursement ID"
    t.uuid "moss_invoice_uuid", comment: "CSV Linked Invoice ID (balance export) = the invoice export's Invoice ID"
    t.bigint "fin_account_id", comment: "The Moss wallet; NULL unless the wallet paid"
    t.bigint "recipient_id", comment: "Person the money is paid to (belongs_to :recipient)"
    t.jsonb "recipient_link_meta", default: {}, null: false, comment: "Provenance of recipient_id (doc/fin/recon_linking.md)"
    t.bigint "clearing_datev_booking_id", comment: "datev_bookings: the clearing booking (creditor -> 36100)"
    t.jsonb "clearing_datev_booking_link_meta", default: {}, null: false, comment: "Provenance of clearing_datev_booking_id (doc/fin/recon_linking.md)"
    t.bigint "camt_transaction_id", comment: "wsjrdp_camt_transactions: the bank transfer that funded a top-up"
    t.jsonb "camt_transaction_link_meta", default: {}, null: false, comment: "Provenance of camt_transaction_id (doc/fin/recon_linking.md)"
    t.boolean "manually_paid", default: false, null: false, comment: "App-side flag: paid on a non-Moss route"
    t.boolean "manually_booked", default: false, null: false, comment: "App-side flag: DATEV bookings created by hand"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Raw Moss fields without a column, keyed by CSV header"
    t.string "source_file", comment: "The CSV file the row was last imported from"
    t.text "comment", default: "", null: false, comment: "App-side free text"
    t.jsonb "additional_info", default: {}, null: false, comment: "App-side annotations"
    t.uuid "all_moss_transaction_uuids", default: [], null: false, comment: "All Transaction Id's this row stands for; contains moss_transaction_uuid", array: true
    t.string "sender_iban", comment: "CSV Bank account (custom statement)"
    t.string "sender_bic", comment: "CSV Bank account (custom statement)"
    t.string "sender_name"
    t.date "value_date", comment: "CSV Value date (custom statement)"
    t.virtual "moss_object_uuid", type: :uuid, null: false, comment: "Identity of the row: Moss Expense id (reimbursement, invoice) or the first seen Transaction ID (card, top-up)", as: "COALESCE(moss_reimbursement_uuid, moss_invoice_uuid, moss_transaction_uuid)", stored: true
    t.bigint "internal_transfer_id"
    t.string "moss_status", comment: "API field `status`: DRAFT, SUBMITTED, REVIEWED, APPROVED, COMPLETED, REJECTED, ..."
    t.string "payment_status", comment: "API field `expenseMetadata.paymentStatus`: NOT_PAID, IN_EXECUTION, COMPLETED, ..."
    t.string "payment_channel", comment: "API field `expenseMetadata.paymentChannel`: WALLET, MANUAL, SEPA_FILE, ...; cards: CARD, APPLE_PAY, ..."
    t.string "export_status", comment: "API field `exportMetadata.exportStatus`"
    t.string "expense_subtype", comment: "API field `expenseSubType`"
    t.string "receipt_status", comment: "API field `expenseMetadata.receiptStatus` (cards)"
    t.string "einvoice_compliance_status", comment: "API field `expenseMetadata.einvoiceEn16931ComplianceStatus` (invoices), `einvoiceComplianceStatus` (cards)"
    t.uuid "created_by_moss_user_uuid", comment: "API field `createdBy` (moss_users.moss_user_uuid)"
    t.string "payment_recipient_type", comment: "API field `expenseMetadata.paymentRecipientType` (reimbursements): USER or SUPPLIER_ACCOUNT"
    t.uuid "payment_recipient_uuid", comment: "API field `expenseMetadata.paymentRecipientId`: a user or a supplier, see payment_recipient_type"
    t.uuid "moss_supplier_uuid", comment: "API field `supplierId` (moss_suppliers.moss_supplier_uuid)"
    t.uuid "moss_card_uuid", comment: "API field `expenseMetadata.cardId` (cards)"
    t.uuid "moss_purchase_request_uuids", default: [], null: false, comment: "API field `expenseMetadata.linkedPurchaseRequestIds` (invoices)", array: true
    t.decimal "valuation_base_amount", precision: 20, scale: 3, comment: "API field `homeAmount.amount`, negative = expense; for a foreign invoice the value before the payment"
    t.datetime "card_paid_at", comment: "API field `expenseMetadata.userTransactionTime` (cards)"
    t.datetime "moss_created_at", comment: "API field `createTime`"
    t.datetime "moss_updated_at", comment: "API field `updateTime`"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.index ["all_moss_transaction_uuids"], name: "index_moss_transactions_all_uuids", using: :gin
    t.index ["camt_transaction_id"], name: "index_moss_transactions_camt"
    t.index ["clearing_datev_booking_id"], name: "index_moss_transactions_clearing_datev"
    t.index ["internal_transfer_id"], name: "index_moss_transactions_on_internal_transfer_id", where: "(internal_transfer_id IS NOT NULL)"
    t.index ["invoice_number"], name: "index_moss_transactions_invoice_number"
    t.index ["moss_invoice_uuid"], name: "index_moss_transactions_invoice_uuid", unique: true, where: "(moss_invoice_uuid IS NOT NULL)"
    t.index ["moss_object_uuid"], name: "index_moss_transactions_object_uuid", unique: true
    t.index ["moss_reimbursement_uuid"], name: "index_moss_transactions_reimbursement_uuid", unique: true, where: "(moss_reimbursement_uuid IS NOT NULL)"
    t.index ["moss_transaction_uuid"], name: "index_moss_transactions_uuid", unique: true
    t.index ["payment_date"], name: "index_moss_transactions_payment_date"
    t.index ["recipient_id"], name: "index_moss_transactions_recipient"
    t.index ["supplier_account_number"], name: "index_moss_transactions_on_supplier_account_number"
    t.index ["total_base_amount"], name: "index_moss_transactions_total_base_amount"
    t.index ["type"], name: "index_moss_transactions_type"
    t.check_constraint "cash_in_transit_account_kind IS NULL OR (cash_in_transit_account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text]))", name: "chk_moss_transactions_cash_in_transit_account_kind"
    t.check_constraint "moss_balance_account_kind IS NULL OR (moss_balance_account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text]))", name: "chk_moss_transactions_moss_balance_account_kind"
    t.check_constraint "supplier_account_kind IS NULL OR (supplier_account_kind::text = ANY (ARRAY['BANK'::character varying::text, 'TRANSIT'::character varying::text, 'CLEARING'::character varying::text, 'LIABILITY'::character varying::text, 'CREDITOR'::character varying::text, 'DEBITOR'::character varying::text, 'INCOME'::character varying::text, 'EXPENSE'::character varying::text, 'EQUITY'::character varying::text, 'UNKNOWN'::character varying::text]))", name: "chk_moss_transactions_supplier_account_kind"
    t.check_constraint "type::text = ANY (ARRAY['MossCardTransaction'::character varying::text, 'MossInvoice'::character varying::text, 'MossReimbursement'::character varying::text, 'MossTopUp'::character varying::text])", name: "chk_moss_transactions_type"
  end

  create_table "moss_users", comment: "Moss users (API /v1/users); mostly one per person", force: :cascade do |t|
    t.uuid "moss_user_uuid", null: false, comment: "Moss user id (API field `id`)"
    t.uuid "moss_organisation_uuid", default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a", comment: "API field `organisationId`"
    t.uuid "moss_team_uuid", comment: "Moss team of the user (API field `teamId`)"
    t.uuid "manager_uuid", comment: "Moss user managing the user (API field `managerId`)"
    t.bigint "person_id", comment: "Hitobito person behind the Moss user; several Moss users may share one"
    t.string "email", comment: "API field `email`"
    t.string "first_name", comment: "API field `firstName`"
    t.string "last_name", comment: "API field `lastName`"
    t.string "phone", comment: "CSV user export column `phone`; not in the API"
    t.string "moss_status", comment: "API field `status`: INVITED, ACTIVE, DEACTIVATED, ..."
    t.string "roles", default: [], null: false, comment: "API field `roles`: USER, TEAMLEAD, ...", array: true
    t.datetime "moss_created_at", comment: "API field `createTime`"
    t.datetime "moss_updated_at", comment: "API field `updateTime`"
    t.datetime "last_seen_at", comment: "Last sync that returned the row"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the row; cleared when it comes back"
    t.text "comment", default: "", null: false, comment: "Hitobito's own note on the row"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "has_bank_account", comment: "CSV user export column `Bankverbindung`; not in the API; NULL is unknown"
    t.boolean "person_not_needed", default: false, null: false, comment: "No Hitobito person is expected for the user; set by hand or by the sync"
    t.jsonb "other_moss_columns", default: {}, null: false, comment: "Fields of a Moss export without a column of their own"
    t.uuid "default_cost_center_uuid", comment: "Default cost center set on the user (a moss_dimension_item_uuid). Sources: MCP"
    t.index "lower((email)::text)", name: "index_moss_users_on_lower_email"
    t.index ["manager_uuid"], name: "index_moss_users_on_manager_uuid"
    t.index ["moss_team_uuid"], name: "index_moss_users_on_moss_team_uuid"
    t.index ["moss_user_uuid"], name: "index_moss_users_on_moss_user_uuid", unique: true
    t.index ["person_id"], name: "index_moss_users_on_person_id"
  end

  create_table "mounted_attributes", force: :cascade do |t|
    t.string "key", null: false
    t.integer "entry_id", null: false
    t.string "entry_type", null: false
    t.text "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "notes", id: :serial, force: :cascade do |t|
    t.integer "subject_id", null: false
    t.integer "author_id", null: false
    t.text "text"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "subject_type"
    t.index ["subject_id"], name: "index_notes_on_subject_id"
  end

  create_table "oauth_access_grants", id: :serial, force: :cascade do |t|
    t.integer "resource_owner_id", null: false
    t.integer "application_id", null: false
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.string "code_challenge"
    t.string "code_challenge_method"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", id: :serial, force: :cascade do |t|
    t.integer "resource_owner_id"
    t.integer "application_id"
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.string "scopes"
    t.string "previous_refresh_token", default: "", null: false
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "skip_consent_screen", default: false
    t.string "additional_audiences"
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "oauth_openid_requests", id: :serial, force: :cascade do |t|
    t.integer "access_grant_id", null: false
    t.string "nonce", null: false
  end

  create_table "payees", force: :cascade do |t|
    t.bigint "person_id"
    t.bigint "payment_id", null: false
    t.string "person_name"
    t.text "person_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_id"], name: "index_payees_on_payment_id"
    t.index ["person_id"], name: "index_payees_on_person_id"
  end

  create_table "payment_provider_configs", force: :cascade do |t|
    t.string "payment_provider"
    t.bigint "invoice_config_id"
    t.integer "status", default: 0, null: false
    t.string "partner_identifier"
    t.string "user_identifier"
    t.string "encrypted_password"
    t.text "encrypted_keys"
    t.datetime "synced_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_config_id"], name: "index_payment_provider_configs_on_invoice_config_id"
  end

  create_table "payment_reminder_config_translations", force: :cascade do |t|
    t.integer "payment_reminder_config_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "title"
    t.string "text"
    t.index ["locale"], name: "index_payment_reminder_config_translations_on_locale"
    t.index ["payment_reminder_config_id"], name: "index_1502ce89689ed6b058f113a54ae6292c8ecef22d"
  end

  create_table "payment_reminder_configs", id: :serial, force: :cascade do |t|
    t.integer "invoice_config_id", null: false
    t.integer "due_days", null: false
    t.integer "level", null: false
    t.boolean "show_invoice_description", default: true, null: false
    t.index ["invoice_config_id"], name: "index_payment_reminder_configs_on_invoice_config_id"
  end

  create_table "payment_reminders", id: :serial, force: :cascade do |t|
    t.integer "invoice_id", null: false
    t.date "due_at", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "title"
    t.string "text"
    t.integer "level"
    t.boolean "show_invoice_description", default: true, null: false
    t.index ["invoice_id"], name: "index_payment_reminders_on_invoice_id"
  end

  create_table "payments", id: :serial, force: :cascade do |t|
    t.integer "invoice_id"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.date "received_at", null: false
    t.string "reference"
    t.string "transaction_identifier"
    t.string "status"
    t.text "transaction_xml"
    t.index ["invoice_id"], name: "index_payments_on_invoice_id"
    t.index ["transaction_identifier"], name: "index_payments_on_transaction_identifier", unique: true
  end

  create_table "people", id: :serial, force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "company_name"
    t.string "nickname"
    t.boolean "company", default: false, null: false
    t.string "email"
    t.string "zip_code"
    t.string "town"
    t.string "country"
    t.string "gender", limit: 1
    t.date "birthday"
    t.text "additional_information"
    t.boolean "contact_data_visible", default: false, null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "encrypted_password"
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.integer "last_label_format_id"
    t.integer "creator_id"
    t.integer "updater_id"
    t.integer "primary_group_id"
    t.integer "failed_attempts", default: 0
    t.datetime "locked_at", precision: nil
    t.string "authentication_token"
    t.boolean "show_global_label_formats", default: true, null: false
    t.string "household_key"
    t.string "event_feed_token"
    t.string "unlock_token"
    t.string "family_key"
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "confirmation_sent_at", precision: nil
    t.string "unconfirmed_email"
    t.string "reset_password_sent_to"
    t.integer "two_factor_authentication"
    t.text "encrypted_two_fa_secret"
    t.string "language", default: "de", null: false
    t.datetime "privacy_policy_accepted_at", precision: nil
    t.datetime "minimized_at", precision: nil
    t.bigint "self_registration_reason_id"
    t.string "self_registration_reason_custom_text", limit: 100
    t.datetime "inactivity_block_warning_sent_at", precision: nil
    t.datetime "blocked_at", precision: nil
    t.string "membership_verify_token"
    t.string "street"
    t.string "housenumber", limit: 20
    t.string "address_care_of"
    t.string "postbox"
    t.string "rdp_association"
    t.string "rdp_association_region"
    t.string "rdp_association_sub_region"
    t.string "rdp_association_group"
    t.string "rdp_association_number"
    t.string "buddy_id"
    t.string "buddy_id_ul"
    t.string "buddy_id_yp"
    t.string "additional_contact_name_a"
    t.string "additional_contact_adress_a"
    t.string "additional_contact_email_a"
    t.string "additional_contact_phone_a"
    t.string "additional_contact_name_b"
    t.string "additional_contact_adress_b"
    t.string "additional_contact_email_b"
    t.string "additional_contact_phone_b"
    t.boolean "additional_contact_single", default: false, null: false
    t.string "upload_contract_pdf"
    t.string "upload_data_agreement_pdf"
    t.string "upload_passport_pdf"
    t.string "upload_recommendation_pdf"
    t.string "upload_medical_pdf"
    t.string "status", default: "registered"
    t.date "contract_upload_at"
    t.date "complete_document_upload_at"
    t.string "sepa_name"
    t.string "sepa_address"
    t.string "sepa_mail"
    t.string "sepa_iban"
    t.string "sepa_bic"
    t.string "sepa_status", default: "ok", null: false
    t.boolean "early_payer"
    t.string "generated_registration_pdf"
    t.boolean "medical_stiko_vaccinations"
    t.text "medical_additional_vaccinations"
    t.text "medical_preexisting_conditions"
    t.text "medical_abnormalities"
    t.text "medical_allergies"
    t.text "medical_eating_disorders"
    t.text "medical_mobility_needs"
    t.text "medical_infectious_diseases"
    t.text "medical_medical_treatment_contact"
    t.text "medical_continuous_medication"
    t.text "medical_needs_medication"
    t.text "medical_self_treatment_medication"
    t.text "medical_mental_health"
    t.text "medical_situational_support"
    t.text "medical_person_of_trust"
    t.text "medical_other"
    t.string "payment_role"
    t.boolean "foto_permission", default: true
    t.string "upload_good_conduct_pdf"
    t.string "upload_photo_permission_pdf"
    t.string "pronoun", default: ""
    t.boolean "passport_germany"
    t.string "passport_nationality"
    t.boolean "passport_approved", default: false
    t.string "languages_spoken"
    t.string "shirt_size"
    t.string "uniform_size"
    t.boolean "can_swim"
    t.string "diet", default: "omnivorous"
    t.string "upload_sepa_pdf"
    t.date "print_at"
    t.string "longitude"
    t.string "latitude"
    t.string "unit_code"
    t.string "cluster_code"
    t.jsonb "additional_info", default: {}
    t.virtual "zero_padded_id", type: :string, as: "\nCASE\n    WHEN (char_length(((id)::character varying)::text) < 4) THEN (lpad(((id)::character varying)::text, 4, '0'::text))::character varying\n    ELSE (id)::character varying\nEND", stored: true
    t.string "wsj_role"
    t.decimal "wsjrdp_total_fee_reduction", precision: 20, scale: 3, default: "0.0", null: false
    t.string "wsjrdp_total_fee_reduction_issue"
    t.text "wsjrdp_total_fee_reduction_hint"
    t.text "wsjrdp_total_fee_reduction_comment"
    t.decimal "wsjrdp_raw_installments_eur", precision: 20, scale: 3, array: true
    t.string "wsjrdp_installments_issue"
    t.text "wsjrdp_installments_comment"
    t.jsonb "wsjrdp_user_preferences", default: {}, null: false, comment: "Per-user preferences"
    t.string "wsjrdp_installments_payment_method"
    t.integer "wsjrdp_installments_payment_plan_id"
    t.decimal "wsjrdp_regular_full_fee_override", precision: 20, scale: 3
    t.decimal "wsjrdp_extra_total_fee_reduction", precision: 20, scale: 3
    t.decimal "wsjrdp_total_fee_override", precision: 20, scale: 3
    t.virtual "wsjrdp_regular_full_fee", type: :decimal, precision: 20, scale: 3, as: "COALESCE(wsjrdp_regular_full_fee_override, (\nCASE payment_role\n    WHEN 'RegularPayer::Group::Unit::Member'::text THEN 3400\n    WHEN 'EarlyPayer::Group::Unit::Member'::text THEN 3400\n    WHEN 'RegularPayer::Group::Unit::Leader'::text THEN 2400\n    WHEN 'EarlyPayer::Group::Unit::Leader'::text THEN 2400\n    WHEN 'RegularPayer::Group::Ist::Member'::text THEN 2600\n    WHEN 'EarlyPayer::Group::Ist::Member'::text THEN 2600\n    WHEN 'RegularPayer::Group::Root::Member'::text THEN 1600\n    WHEN 'EarlyPayer::Group::Root::Member'::text THEN 1600\n    WHEN 'RegularPayer::Group::Extern::Member'::text THEN 0\n    WHEN 'EarlyPayer::Group::Extern::Member'::text THEN 0\n    ELSE\n    CASE\n        WHEN ((status)::text = ANY (ARRAY[('registered'::character varying)::text, ('deregistration_noted'::character varying)::text, ('deregistered'::character varying)::text])) THEN 0\n        ELSE 10000000\n    END\nEND)::numeric)", stored: true
    t.virtual "wsjrdp_total_fee", type: :decimal, precision: 20, scale: 3, as: "COALESCE(wsjrdp_total_fee_override, GREATEST(((COALESCE(wsjrdp_regular_full_fee_override, (\nCASE payment_role\n    WHEN 'RegularPayer::Group::Unit::Member'::text THEN 3400\n    WHEN 'EarlyPayer::Group::Unit::Member'::text THEN 3400\n    WHEN 'RegularPayer::Group::Unit::Leader'::text THEN 2400\n    WHEN 'EarlyPayer::Group::Unit::Leader'::text THEN 2400\n    WHEN 'RegularPayer::Group::Ist::Member'::text THEN 2600\n    WHEN 'EarlyPayer::Group::Ist::Member'::text THEN 2600\n    WHEN 'RegularPayer::Group::Root::Member'::text THEN 1600\n    WHEN 'EarlyPayer::Group::Root::Member'::text THEN 1600\n    WHEN 'RegularPayer::Group::Extern::Member'::text THEN 0\n    WHEN 'EarlyPayer::Group::Extern::Member'::text THEN 0\n    ELSE\n    CASE\n        WHEN ((status)::text = ANY (ARRAY[('registered'::character varying)::text, ('deregistration_noted'::character varying)::text, ('deregistered'::character varying)::text])) THEN 0\n        ELSE 10000000\n    END\nEND)::numeric) - COALESCE(wsjrdp_total_fee_reduction, (0)::numeric)) - COALESCE(wsjrdp_extra_total_fee_reduction, (0)::numeric)), (0)::numeric))", stored: true
    t.string "contract_status", default: "none", null: false
    t.datetime "contract_confirmed_at"
    t.datetime "contract_ended_at"
    t.string "contract_confirmed_by_type"
    t.bigint "contract_confirmed_by_id"
    t.jsonb "jamboree_data", default: {}, null: false
    t.boolean "jamboree_data_confirmed", default: false, null: false
    t.boolean "uniform_long_sleeve"
    t.boolean "uniform_order"
    t.string "headgear"
    t.string "patrol"
    t.date "sepa_mandate_date", comment: "date of the SEPA mandate"
    t.integer "wsj_registration_number"
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, ((((((((((((((((((((((((((((((((((((((((((((((COALESCE((first_name)::text, ''::text) || ' '::text) || COALESCE((last_name)::text, ''::text)) || ' '::text) || COALESCE((company_name)::text, ''::text)) || ' '::text) || COALESCE((nickname)::text, ''::text)) || ' '::text) || COALESCE((email)::text, ''::text)) || ' '::text) || COALESCE((street)::text, ''::text)) || ' '::text) || COALESCE((housenumber)::text, ''::text)) || ' '::text) || COALESCE((zip_code)::text, ''::text)) || ' '::text) || COALESCE((town)::text, ''::text)) || ' '::text) || COALESCE((country)::text, ''::text)) || ' '::text) || COALESCE(additional_information, ''::text)) || ' '::text) || COALESCE((id)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_name_a)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_adress_a)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_email_a)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_phone_a)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_name_b)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_adress_b)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_email_b)::text, ''::text)) || ' '::text) || COALESCE((additional_contact_phone_b)::text, ''::text)) || ' '::text) || COALESCE((sepa_name)::text, ''::text)) || ' '::text) || COALESCE((sepa_address)::text, ''::text)) || ' '::text) || COALESCE((sepa_mail)::text, ''::text)) || ' '::text) || COALESCE((sepa_iban)::text, ''::text)))", stored: true
    t.index ["authentication_token"], name: "index_people_on_authentication_token"
    t.index ["confirmation_token"], name: "index_people_on_confirmation_token", unique: true
    t.index ["contract_confirmed_by_type", "contract_confirmed_by_id"], name: "index_people_on_contract_confirmed_by"
    t.index ["email"], name: "index_people_on_email", unique: true
    t.index ["event_feed_token"], name: "index_people_on_event_feed_token", unique: true
    t.index ["first_name"], name: "index_people_on_first_name"
    t.index ["household_key"], name: "index_people_on_household_key"
    t.index ["jamboree_data_confirmed"], name: "index_people_on_jamboree_data_confirmed"
    t.index ["last_name"], name: "index_people_on_last_name"
    t.index ["reset_password_token"], name: "index_people_on_reset_password_token", unique: true
    t.index ["search_column"], name: "people_search_column_gin_idx", using: :gin
    t.index ["self_registration_reason_id"], name: "index_people_on_self_registration_reason_id"
    t.index ["unlock_token"], name: "index_people_on_unlock_token", unique: true
    t.index ["wsjrdp_installments_payment_plan_id"], name: "index_people_on_wsjrdp_installments_payment_plan_id"
    t.check_constraint "(wsjrdp_installments_payment_method IS NULL) = (wsjrdp_raw_installments_eur IS NULL)", name: "chk_people_wsjrdp_installments_payment_method_iff_plan"
  end

  create_table "people_filters", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.integer "group_id"
    t.string "group_type"
    t.text "filter_chain"
    t.string "range", default: "deep"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["group_id", "group_type"], name: "index_people_filters_on_group_id_and_group_type"
  end

  create_table "person_add_request_ignored_approvers", id: :serial, force: :cascade do |t|
    t.integer "group_id", null: false
    t.integer "person_id", null: false
    t.index ["group_id", "person_id"], name: "person_add_request_ignored_approvers_index", unique: true
  end

  create_table "person_add_requests", id: :serial, force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "requester_id", null: false
    t.string "type", null: false
    t.integer "body_id", null: false
    t.string "role_type"
    t.datetime "created_at", precision: nil, null: false
    t.index ["person_id"], name: "index_person_add_requests_on_person_id"
    t.index ["type", "body_id"], name: "index_person_add_requests_on_type_and_body_id"
  end

  create_table "person_duplicates", force: :cascade do |t|
    t.integer "person_1_id", null: false
    t.integer "person_2_id", null: false
    t.boolean "ignore", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["person_1_id", "person_2_id"], name: "index_person_duplicates_on_person_1_id_and_person_2_id", unique: true
  end

  create_table "phone_numbers", id: :serial, force: :cascade do |t|
    t.string "contactable_type", null: false
    t.integer "contactable_id", null: false
    t.string "number", null: false
    t.string "label"
    t.boolean "public", default: true, null: false
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, COALESCE((number)::text, ''::text))", stored: true
    t.index ["contactable_id", "contactable_type"], name: "index_phone_numbers_on_contactable_id_and_contactable_type"
    t.index ["search_column"], name: "phone_numbers_search_column_gin_idx", using: :gin
  end

  create_table "qualification_kind_translations", force: :cascade do |t|
    t.integer "qualification_kind_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "label", null: false
    t.string "description", limit: 1023
    t.index ["locale"], name: "index_qualification_kind_translations_on_locale"
    t.index ["qualification_kind_id"], name: "index_qualification_kind_translations_on_qualification_kind_id"
  end

  create_table "qualification_kinds", id: :serial, force: :cascade do |t|
    t.integer "validity"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.datetime "deleted_at", precision: nil
    t.integer "reactivateable"
    t.decimal "required_training_days", precision: 5, scale: 2
  end

  create_table "qualifications", id: :serial, force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "qualification_kind_id", null: false
    t.date "start_at", null: false
    t.date "finish_at"
    t.string "origin"
    t.date "qualified_at"
    t.index ["person_id"], name: "index_qualifications_on_person_id"
    t.index ["qualification_kind_id"], name: "index_qualifications_on_qualification_kind_id"
  end

  create_table "related_role_types", id: :serial, force: :cascade do |t|
    t.integer "relation_id"
    t.string "role_type", null: false
    t.string "relation_type"
    t.index ["relation_id", "relation_type"], name: "index_related_role_types_on_relation_id_and_relation_type"
    t.index ["role_type"], name: "index_related_role_types_on_role_type"
  end

  create_table "role_type_orders", force: :cascade do |t|
    t.string "name"
    t.integer "order_weight"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "roles", id: :serial, force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "group_id", null: false
    t.string "type", null: false
    t.string "label"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.datetime "archived_at", precision: nil
    t.boolean "terminated", default: false, null: false
    t.date "start_on"
    t.date "end_on"
    t.index ["person_id", "group_id"], name: "index_roles_on_person_id_and_group_id"
    t.index ["type"], name: "index_roles_on_type"
  end

  create_table "self_registration_reason_translations", force: :cascade do |t|
    t.bigint "self_registration_reason_id", null: false
    t.string "locale", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "text", null: false
    t.index ["locale"], name: "index_self_registration_reason_translations_on_locale"
    t.index ["self_registration_reason_id"], name: "index_d351072d2828208df6f5a55e3d6d5f361a7c23ea"
  end

  create_table "self_registration_reasons", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "service_tokens", id: :serial, force: :cascade do |t|
    t.integer "layer_group_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "token", null: false
    t.datetime "last_access", precision: nil
    t.boolean "people", default: false
    t.boolean "groups", default: false
    t.boolean "events", default: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "invoices", default: false, null: false
    t.boolean "event_participations", default: false, null: false
    t.boolean "mailing_lists", default: false, null: false
    t.string "permission", default: "layer_read", null: false
    t.integer "acting_person_id"
    t.string "scopes", default: [], null: false, array: true
    t.string "stage"
    t.string "hmac_secret_key_fingerprint"
    t.jsonb "additional_info", default: {}, null: false
    t.index ["acting_person_id"], name: "index_service_tokens_on_acting_person_id"
  end

  create_table "sessions", id: :serial, force: :cascade do |t|
    t.string "session_id", null: false
    t.text "data"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.bigint "person_id"
    t.index ["person_id"], name: "index_sessions_on_person_id"
    t.index ["session_id"], name: "index_sessions_on_session_id"
    t.index ["updated_at"], name: "index_sessions_on_updated_at"
  end

  create_table "social_accounts", id: :serial, force: :cascade do |t|
    t.string "contactable_type", null: false
    t.integer "contactable_id", null: false
    t.string "name", null: false
    t.string "label"
    t.boolean "public", default: true, null: false
    t.virtual "search_column", type: :tsvector, as: "to_tsvector('simple'::regconfig, COALESCE((name)::text, ''::text))", stored: true
    t.index ["contactable_id", "contactable_type"], name: "index_social_accounts_on_contactable_id_and_contactable_type"
    t.index ["search_column"], name: "social_accounts_search_column_gin_idx", using: :gin
  end

  create_table "subscription_tags", force: :cascade do |t|
    t.boolean "excluded", default: false
    t.integer "subscription_id", null: false
    t.integer "tag_id", null: false
    t.index ["subscription_id"], name: "index_subscription_tags_on_subscription_id"
    t.index ["tag_id"], name: "index_subscription_tags_on_tag_id"
  end

  create_table "subscriptions", id: :serial, force: :cascade do |t|
    t.integer "mailing_list_id", null: false
    t.string "subscriber_type", null: false
    t.integer "subscriber_id", null: false
    t.boolean "excluded", default: false, null: false
    t.index ["mailing_list_id"], name: "index_subscriptions_on_mailing_list_id"
    t.index ["subscriber_id", "subscriber_type"], name: "index_subscriptions_on_subscriber_id_and_subscriber_type"
  end

  create_table "table_displays", id: :serial, force: :cascade do |t|
    t.integer "person_id", null: false
    t.text "selected"
    t.string "table_model_class", null: false
    t.index ["person_id", "table_model_class"], name: "index_table_displays_on_person_id_and_table_model_class", unique: true
  end

  create_table "taggings", id: :serial, force: :cascade do |t|
    t.integer "tag_id"
    t.string "taggable_type"
    t.integer "taggable_id"
    t.string "tagger_type"
    t.integer "tagger_id"
    t.string "context", limit: 128
    t.datetime "created_at", precision: nil
    t.string "hitobito_tooltip"
    t.string "tenant", limit: 128
    t.index ["context"], name: "index_taggings_on_context"
    t.index ["tag_id", "taggable_id", "taggable_type", "context", "tagger_id", "tagger_type"], name: "taggings_idx", unique: true
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
    t.index ["taggable_id", "taggable_type", "context"], name: "index_taggings_on_taggable_id_and_taggable_type_and_context"
    t.index ["taggable_id", "taggable_type", "tagger_id", "context"], name: "taggings_idy"
    t.index ["taggable_id"], name: "index_taggings_on_taggable_id"
    t.index ["taggable_type"], name: "index_taggings_on_taggable_type"
    t.index ["tagger_id", "tagger_type"], name: "index_taggings_on_tagger_id_and_tagger_type"
    t.index ["tagger_id"], name: "index_taggings_on_tagger_id"
    t.index ["tenant"], name: "index_taggings_on_tenant"
  end

  create_table "tags", id: :serial, force: :cascade do |t|
    t.string "name"
    t.integer "taggings_count", default: 0
    t.index ["name"], name: "index_tags_on_name", unique: true
  end

  create_table "versions", id: :serial, force: :cascade do |t|
    t.string "item_type", null: false
    t.integer "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object"
    t.text "object_changes"
    t.string "main_type"
    t.integer "main_id"
    t.datetime "created_at", precision: nil
    t.string "whodunnit_type", default: "Person", null: false
    t.string "mutation_id"
    t.jsonb "wsjrdp_data", default: {}, null: false
    t.jsonb "additional_info", default: {}, null: false
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
    t.index ["main_id", "main_type"], name: "index_versions_on_main_id_and_main_type"
    t.index ["mutation_id"], name: "index_versions_on_mutation_id"
    t.index ["wsjrdp_data"], name: "index_versions_on_wsjrdp_data", opclass: :jsonb_path_ops, using: :gin
  end

  create_table "wsj27_rdp_fee_rules", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.datetime "deleted_at"
    t.bigint "people_id"
    t.bigint "prev_rule_id", comment: "Previous (now marked as deleted) rule if any, to be used if installment plans and/or total fee reductions are updated"
    t.string "custom_installments_comment"
    t.string "custom_installments_issue", comment: "Link to helpdesk issue agreeing the custom installments, used in custom contract"
    t.integer "custom_installments_starting_year", comment: "starting year for entires in custom_installments_cents"
    t.integer "custom_installments_cents", comment: "list of custom monthly installments starting in January of custom_installments_year", array: true
    t.string "total_fee_reduction_comment", comment: "Comment explaining the total fee reduction"
    t.integer "total_fee_reduction_cents", default: 0, comment: "Reduction of the total fee in cents"
    t.string "status", default: "planned", null: false
    t.datetime "activated_at"
    t.string "custom_installments_payment_method"
    t.integer "custom_installments_payment_plan_id"
    t.jsonb "additional_info", default: {}, null: false
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.integer "activated_by_id"
    t.integer "deleted_by_id"
    t.index ["activated_by_id"], name: "index_wsj27_rdp_fee_rules_on_activated_by_id"
    t.index ["created_by_id"], name: "index_wsj27_rdp_fee_rules_on_created_by_id"
    t.index ["custom_installments_payment_plan_id"], name: "index_wsj27_rdp_fee_rules_on_payment_plan_id"
    t.index ["deleted_by_id"], name: "index_wsj27_rdp_fee_rules_on_deleted_by_id"
    t.index ["people_id", "status"], name: "index_wsj27_rdp_fee_rules_on_people_id_and_status", unique: true, where: "(deleted_at IS NULL)"
    t.index ["people_id"], name: "index_wsj27_rdp_fee_rules_on_people_id"
    t.index ["prev_rule_id"], name: "index_wsj27_rdp_fee_rules_on_prev_rule_id"
    t.index ["updated_by_id"], name: "index_wsj27_rdp_fee_rules_on_updated_by_id"
    t.check_constraint "(custom_installments_payment_method IS NULL) = (custom_installments_starting_year IS NULL OR custom_installments_cents IS NULL)", name: "chk_wsj27_rdp_fee_rules_payment_method_iff_plan"
  end

  create_table "wsjrdp_camt_transactions", id: :serial, force: :cascade do |t|
    t.string "camt_type", null: false
    t.string "account_identification", null: false
    t.string "account_servicer_reference", null: false, comment: "<AcctSvcrRef>"
    t.string "credit_debit_indication", null: false, comment: "<CdtDbtInd>"
    t.string "base_currency", default: "EUR", null: false, comment: "Base/ledger currency, always EUR (check-constrained)"
    t.date "value_date", null: false
    t.string "description", null: false
    t.string "message_identification", comment: "<MsgId>"
    t.datetime "message_creation_date_time", comment: "<CreDtTm>"
    t.string "report_identification", comment: "<Stmt><Id>|<Rpt>..."
    t.integer "report_electronic_sequence_number", comment: "<Stmt><ElctrncSeqNb>|<Rpt>..."
    t.integer "report_legal_sequence_number", comment: "<Stmt><LglSeqNb>|<Rpt>..."
    t.integer "report_page_number", comment: "<Stmt><StmtPgntn><PgNb>|<Rpt>..."
    t.datetime "report_creation_date_time", comment: "<Stmt><CreDtTm>|<Rpt>..."
    t.string "status", default: "NULL", null: false, comment: "<Ntry><Sts><Cd>"
    t.string "additional_entry_info", comment: "<AddtlNtryInf>"
    t.date "booking_date"
    t.integer "number_of_transactions", default: 1, null: false, comment: "Number of <Ntry><NtryDtls><TxDtls>"
    t.integer "transaction_details_index", default: 0, null: false
    t.text "comment", default: "", null: false
    t.jsonb "references", default: {}, null: false, comment: "<Ntry><NtryDtls><TxDtls><Refs>"
    t.string "endtoend_id"
    t.string "mandate_id"
    t.string "bank_transaction_code", comment: "<BkTxCd>"
    t.string "bank_transaction_code_dk"
    t.string "return_reason", comment: "<Ntry><NtryDtls><TxDtls><RtrInf><Rsn><Cd>"
    t.string "cdtr_name"
    t.string "cdtr_iban"
    t.string "cdtr_bic"
    t.string "cdtr_address"
    t.string "dbtr_name"
    t.string "dbtr_iban"
    t.string "dbtr_bic"
    t.string "dbtr_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.datetime "deleted_at"
    t.bigint "entry_id", comment: "the entry this transaction belongs to"
    t.bigint "replaced_by_id", comment: "for soft delete"
    t.bigint "replaces_id", comment: "for soft delete"
    t.bigint "reversed_by_id", comment: "for reversal bookings"
    t.bigint "reverses_id", comment: "for reversal bookings"
    t.bigint "partially_reverses_id", comment: "for partial reversals"
    t.bigint "subject_id"
    t.string "subject_type"
    t.bigint "fin_account_id"
    t.bigint "payment_initiation_id"
    t.bigint "partially_reverses_payment_initiation_id"
    t.bigint "direct_debit_payment_info_id"
    t.jsonb "ntry", comment: "<Ntry>"
    t.jsonb "tx_dtls", comment: "<TxDtls>"
    t.jsonb "additional_info", default: {}
    t.string "entry_or_details", default: "entry", null: false, comment: "'entry' (Ntry) or 'details' (TxDtls)"
    t.bigint "datev_booking_id", comment: "Optional 1:1 (<-> datev_bookings)"
    t.jsonb "datev_booking_link_meta", default: {}, null: false
    t.string "cost_center_number"
    t.string "sphere_number", default: "3", comment: "Tax sphere (steuerliche Sphäre)"
    t.bigint "account_id"
    t.string "account_type"
    t.bigint "offsetting_account_id"
    t.string "offsetting_account_type"
    t.string "datev_posting_text", comment: "DATEV Buchungstext"
    t.string "datev_document_field_1", comment: "DATEV Belegfeld 1"
    t.string "datev_document_field_2", comment: "DATEV Belegfeld 2"
    t.jsonb "datev_beleginfo", default: [], null: false, comment: "DATEV Beleginfo as [{num,key,value}] (like datev_bookings.beleginfo)"
    t.jsonb "datev_zusatzinformation", default: [], null: false, comment: "DATEV Zusatzinformation as [{num,key,value}] (like datev_bookings.zusatzinformation)"
    t.bigint "datev_booking_batch_id", comment: "Optional n:1 (<-> datev_booking_batches)"
    t.bigint "imported_subject_id", comment: "Person derived at import time"
    t.string "imported_subject_type", comment: "Polymorphic type for imported_subject_id (usually 'Person')"
    t.jsonb "imported_subject_link_meta", default: {}, null: false, comment: "Link metadata for imported_subject_id"
    t.jsonb "subject_link_meta", default: {}, null: false, comment: "Link metadata for subject_id"
    t.string "category"
    t.string "sub_category"
    t.string "source_file", comment: "CAMT file that inserted or last genuinely changed this row"
    t.decimal "signed_base_amount", precision: 20, scale: 3, null: false, comment: "Signed booking amount in the base currency (EUR), account perspective (+ = inflow: CRDT +, DBIT -)"
    t.virtual "base_amount", type: :decimal, precision: 20, scale: 3, comment: "Sign-less base-currency amount", as: "abs(signed_base_amount)", stored: true
    t.virtual "debit_credit", type: :string, comment: "Debit/credit (C/D) derived from the ISO credit_debit_indication", as: "\nCASE\n    WHEN ((credit_debit_indication)::text = 'CRDT'::text) THEN 'C'::text\n    ELSE 'D'::text\nEND", stored: true
    t.bigint "direct_debit_pre_notification_id", comment: "The debit this bank transaction concerns: its return, or its single collection (TxDtls)"
    t.virtual "bank_transaction_domain", type: :string, comment: "ISO Bank Transaction Code: Domain (e.g. PMNT), from bank_transaction_code", as: "NULLIF(split_part((bank_transaction_code)::text, '+'::text, 1), ''::text)", stored: true
    t.virtual "bank_transaction_family", type: :string, comment: "ISO Bank Transaction Code: Family (e.g. IDDT), from bank_transaction_code", as: "NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text)", stored: true
    t.virtual "bank_transaction_sub_family", type: :string, comment: "ISO Bank Transaction Code: SubFamily (e.g. UPDD), from bank_transaction_code", as: "NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text)", stored: true
    t.virtual "gvc", type: :string, comment: "Geschäftsvorfallcode of the German banks (e.g. 109), from bank_transaction_code_dk", as: "NULLIF(split_part((bank_transaction_code_dk)::text, '+'::text, 2), ''::text)", stored: true
    t.virtual "return_kind", type: :string, comment: "What came back: direct_debit, credit_transfer, received_credit_transfer, received_direct_debit, other; NULL for no return", as: "\nCASE\n    WHEN ((NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) = 'IDDT'::text) AND (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text) = ANY (ARRAY['UPDD'::text, 'RCDD'::text, 'PRDD'::text]))) THEN 'direct_debit'::text\n    WHEN ((NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) = ANY (ARRAY['ICDT'::text, 'IRCT'::text])) AND (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text) = ANY (ARRAY['RRTN'::text, 'XRTN'::text]))) THEN 'credit_transfer'::text\n    WHEN ((NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) = ANY (ARRAY['RCDT'::text, 'RRCT'::text])) AND (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text) = ANY (ARRAY['RRTN'::text, 'XRTN'::text]))) THEN 'received_credit_transfer'::text\n    WHEN ((NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) = 'RDDT'::text) AND (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text) = ANY (ARRAY['UPDD'::text, 'RCDD'::text, 'PRDD'::text]))) THEN 'received_direct_debit'::text\n    WHEN (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 3), ''::text) = ANY (ARRAY['UPCT'::text, 'UPCQ'::text, 'RRTN'::text, 'XRTN'::text])) THEN 'other'::text\n    WHEN ((return_reason IS NOT NULL) AND ((NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) IS NULL) OR (NULLIF(split_part((bank_transaction_code)::text, '+'::text, 2), ''::text) = 'NTAV'::text))) THEN\n    CASE\n        WHEN (mandate_id IS NOT NULL) THEN 'direct_debit'::text\n        ELSE 'other'::text\n    END\n    WHEN (return_reason IS NOT NULL) THEN 'other'::text\n    ELSE NULL::text\nEND", stored: true
    t.bigint "internal_transfer_id"
    t.index ["account_identification", "camt_type", "account_servicer_reference", "transaction_details_index"], name: "idx_on_account_identification_camt_type_account_ser_ed8a97a4ae", unique: true, where: "(deleted_at IS NULL)"
    t.index ["account_identification"], name: "index_wsjrdp_camt_transactions_on_account_identification"
    t.index ["bank_transaction_family", "bank_transaction_sub_family"], name: "index_wsjrdp_camt_transactions_btc_family_sub_family"
    t.index ["datev_booking_batch_id"], name: "index_wsjrdp_camt_transactions_on_datev_booking_batch_id"
    t.index ["datev_booking_id"], name: "index_wsjrdp_camt_transactions_on_datev_booking_id", unique: true
    t.index ["direct_debit_payment_info_id"], name: "index_wsjrdp_camt_transactions_on_direct_debit_payment_info_id"
    t.index ["direct_debit_pre_notification_id"], name: "idx_on_direct_debit_pre_notification_id_c68aaccc0f"
    t.index ["entry_id"], name: "index_wsjrdp_camt_transactions_on_entry_id"
    t.index ["gvc"], name: "index_wsjrdp_camt_transactions_on_gvc"
    t.index ["internal_transfer_id"], name: "index_wsjrdp_camt_transactions_on_internal_transfer_id", where: "(internal_transfer_id IS NOT NULL)"
    t.index ["payment_initiation_id"], name: "index_wsjrdp_camt_transactions_on_payment_initiation_id"
    t.index ["return_kind"], name: "index_wsjrdp_camt_transactions_on_return_kind", where: "(return_kind IS NOT NULL)"
    t.index ["subject_id", "subject_type"], name: "index_wsjrdp_camt_transactions_on_subject_id_and_subject_type"
    t.check_constraint "base_currency::text = 'EUR'::text", name: "chk_wsjrdp_camt_tx_base_currency"
    t.check_constraint "credit_debit_indication::text = ANY (ARRAY['CRDT'::character varying::text, 'DBIT'::character varying::text])", name: "chk_wsjrdp_camt_tx_credit_debit_indication"
  end

  create_table "wsjrdp_configs", id: :serial, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.boolean "active", default: true, null: false
    t.jsonb "config", default: {}, null: false
    t.index ["active"], name: "index_wsjrdp_configs_on_active", unique: true, where: "active"
  end

  create_table "wsjrdp_cost_centers", comment: "cost centers (synced with both DATEV and Moss)", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "number", null: false, comment: "Moss: cost center, DATEV: KOST2 (SKR42), KOST1 (SKR03)"
    t.string "name"
    t.string "short_name"
    t.decimal "budget_2025", precision: 20, scale: 3, comment: "Budget 2025; NULL = not set"
    t.decimal "budget_2026", precision: 20, scale: 3, comment: "Budget 2026; NULL = not set"
    t.decimal "budget_2027", precision: 20, scale: 3, comment: "Budget 2027; NULL = not set"
    t.decimal "budget_2028", precision: 20, scale: 3, comment: "Budget 2028; NULL = not set"
    t.decimal "explicit_total_budget", precision: 20, scale: 3, comment: "Explicitly set total budget for the whole period; NULL = not set"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.virtual "display_short_name", type: :string, comment: "Generated: short_name, falling back to name, then ''. The one place defining how a short display name is derived.", as: "COALESCE(NULLIF((short_name)::text, ''::text), NULLIF((name)::text, ''::text), ''::text)", stored: true
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.virtual "effective_total_budget", type: :decimal, precision: 20, scale: 3, comment: "Displayed total: yearly sum or explicit_total_budget, whichever is larger in absolute value; generated, not writable", as: "\nCASE\n    WHEN (COALESCE(budget_2025, budget_2026, budget_2027, budget_2028) IS NULL) THEN explicit_total_budget\n    WHEN ((explicit_total_budget IS NULL) OR (abs((((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))) > abs(explicit_total_budget))) THEN (((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))\n    ELSE explicit_total_budget\nEND", stored: true
    t.boolean "is_unit_cost_center", default: false
    t.uuid "moss_uuid", comment: "UUID of the Moss record that owns the number"
    t.string "status", default: "active", null: false, comment: "Where the number shows; set by the Moss sync or by hand"
    t.datetime "datev_seen_at", comment: "Creation time of the last DATEV file that contained the number"
    t.index ["moss_uuid"], name: "index_wsjrdp_cost_centers_on_moss_uuid", unique: true, where: "(moss_uuid IS NOT NULL)"
    t.index ["number"], name: "index_wsjrdp_cost_centers_on_number", unique: true
    t.check_constraint "number::text ~ '^[A-Za-z0-9]+$'::text OR ascii(number::text) >= 33 AND ascii(number::text) <= 126 AND number::text !~ '^[A-Za-z0-9]'::text", name: "chk_cost_center_number_format"
  end

  create_table "wsjrdp_credentials", comment: "Credentials to access outside services", force: :cascade do |t|
    t.string "kind", null: false
    t.string "account_key", null: false, comment: "Names the account within its kind"
    t.string "stage", null: false, comment: "Stage the version works in, e.g. production"
    t.text "comment", default: "", null: false, comment: "Comment on this version"
    t.string "name", comment: "Optional name of the version, e.g. the key's name at the provider"
    t.jsonb "public_data", default: {}, null: false
    t.jsonb "secret_data", default: {}, null: false, comment: "The secret fields, each sealed by itself with the version's key"
    t.string "scheme", null: false, comment: "How secret_data is sealed: rails-me-v1"
    t.string "encryption_key_fingerprint", null: false, comment: "Fingerprint of the key that sealed secret_data: hex(SHA-256(its 64 hex digits, lower-case))"
    t.string "encryption_key_label", comment: "Label of the encryption key"
    t.datetime "valid_from"
    t.datetime "expires_at"
    t.datetime "revoked_at"
    t.integer "remind_days_before", default: [], null: false, comment: "Lead times in days, e.g. {30,14,3}; empty = the kind's default", array: true
    t.string "remind_emails", default: [], null: false, comment: "Free mail addresses", array: true
    t.datetime "reminded_at", default: [], null: false, comment: "Reserved: one entry per reminder mail that went out", array: true
    t.datetime "last_success_at"
    t.datetime "last_failure_at"
    t.text "last_failure_message"
    t.bigint "author_id"
    t.string "author_type", default: "Person"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_wsjrdp_credentials_on_author_type_and_author_id"
    t.index ["stage", "kind", "account_key"], name: "index_wsjrdp_credentials_on_stage_and_kind_and_account_key"
  end

  create_table "wsjrdp_deregistration_events", force: :cascade do |t|
    t.bigint "deregistration_id", null: false
    t.string "event", null: false
    t.string "action"
    t.string "from_status"
    t.string "to_status"
    t.datetime "occurred_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "actor_type", default: "Person"
    t.bigint "actor_id"
    t.text "comment", default: "", null: false
    t.jsonb "field_changes", default: {}, null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.index ["action"], name: "index_wsjrdp_deregistration_events_on_action"
    t.index ["actor_type", "actor_id"], name: "index_wsjrdp_deregistration_events_on_actor"
    t.index ["deregistration_id", "occurred_at"], name: "index_wsjrdp_deregistration_events_on_deregistration"
    t.index ["event"], name: "index_wsjrdp_deregistration_events_on_event"
  end

  create_table "wsjrdp_deregistrations", force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "number", null: false
    t.string "status", default: "recorded", null: false
    t.bigint "replaces_id"
    t.string "kind", default: "withdrawal", null: false
    t.string "issue"
    t.date "requested_date"
    t.date "effective_date"
    t.date "reply_due_date"
    t.decimal "actual_compensation", precision: 20, scale: 3
    t.string "actual_compensation_currency", default: "EUR", null: false
    t.boolean "show_contractual_compensation", default: true, null: false
    t.jsonb "form_options", default: {}, null: false
    t.datetime "form_sent_at"
    t.jsonb "form_snapshot", default: {}, null: false
    t.bigint "sent_form_document_id"
    t.bigint "signed_form_document_id"
    t.datetime "signed_form_received_at"
    t.datetime "closed_at"
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "refund_account_number"
    t.string "refund_account_type"
    t.jsonb "refund_account_link_meta", default: {}, null: false
    t.index ["person_id", "number"], name: "index_wsjrdp_deregistrations_on_person_id_and_number", unique: true
    t.index ["replaces_id"], name: "index_wsjrdp_deregistrations_on_replaces_id"
    t.index ["sent_form_document_id"], name: "index_wsjrdp_deregistrations_on_sent_form_document_id"
    t.index ["signed_form_document_id"], name: "index_wsjrdp_deregistrations_on_signed_form_document_id"
    t.index ["status"], name: "index_wsjrdp_deregistrations_on_status"
    t.check_constraint "number >= 1", name: "chk_wsjrdp_deregistrations_number"
  end

  create_table "wsjrdp_direct_debit_payment_infos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.bigint "payment_initiation_id"
    t.string "payment_information_identification"
    t.boolean "batch_booking", default: true, null: false
    t.integer "number_of_transactions"
    t.bigint "control_sum_cents"
    t.string "payment_type_instrument", default: "CORE", null: false
    t.string "debit_sequence_type", default: "OOFF"
    t.date "requested_collection_date"
    t.string "cdtr_name"
    t.string "cdtr_iban"
    t.string "cdtr_bic"
    t.string "creditor_id", default: "DE81WSJ00002017275"
    t.string "cdtr_address"
    t.jsonb "additional_info", default: {}, null: false
    t.index ["payment_initiation_id"], name: "idx_on_payment_initiation_id_c4d3672197"
  end

  create_table "wsjrdp_direct_debit_pre_notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.bigint "payment_initiation_id", null: false
    t.bigint "direct_debit_payment_info_id"
    t.bigint "subject_id"
    t.string "subject_type", default: "Person"
    t.bigint "author_id"
    t.string "author_type", default: "Person"
    t.boolean "try_skip", default: false, null: false, comment: "Use to request skipping of the notified payment"
    t.string "payment_status", default: "pre_notified", null: false, comment: "One of pre_notified, skipped, xml_generated"
    t.string "email_from", default: "info@worldscoutjamboree.de", null: false
    t.string "email_to", array: true
    t.string "email_cc", array: true
    t.string "email_bcc", array: true
    t.string "email_reply_to", array: true
    t.string "dbtr_name", null: false
    t.string "dbtr_iban", null: false
    t.string "dbtr_bic"
    t.string "dbtr_address"
    t.string "amount_currency", default: "EUR", null: false
    t.integer "amount_cents", null: false
    t.string "debit_sequence_type", default: "OOFF", null: false, comment: "One of OOFF, FRST, RCUR, FNAL"
    t.date "collection_date"
    t.string "mandate_id"
    t.date "mandate_date"
    t.string "description", null: false
    t.string "endtoend_id"
    t.string "payment_role"
    t.string "creditor_id", default: "DE81WSJ00002017275", null: false
    t.integer "pre_notified_amount_cents"
    t.text "comment", default: ""
    t.string "cdtr_name", default: "Ring deutscher Pfadfinder*innenverbände e.V.", null: false
    t.string "cdtr_iban", default: "DE13370601932001939044", null: false
    t.string "cdtr_bic", default: "GENODED1PAX", null: false
    t.string "cdtr_address", default: "Chausseestraße 128/129, 10115 Berlin", null: false
    t.jsonb "additional_info", default: {}, null: false
    t.string "ref_type"
    t.bigint "ref_id"
    t.bigint "replaces_id"
    t.bigint "receipt_document_id"
    t.index ["author_type", "author_id"], name: "idx_on_author_type_author_id_71103f7220"
    t.index ["direct_debit_payment_info_id"], name: "idx_on_direct_debit_payment_info_id_48e9587e08"
    t.index ["endtoend_id"], name: "index_wsjrdp_direct_debit_pre_notifications_on_endtoend_id"
    t.index ["mandate_id"], name: "index_wsjrdp_direct_debit_pre_notifications_on_mandate_id"
    t.index ["payment_initiation_id"], name: "idx_on_payment_initiation_id_3f1ba63efb"
    t.index ["receipt_document_id"], name: "index_wsjrdp_direct_debit_pre_notifications_on_receipt_document"
    t.index ["ref_type", "ref_id"], name: "index_wsjrdp_direct_debit_pre_notifications_on_ref"
    t.index ["replaces_id"], name: "index_wsjrdp_direct_debit_pre_notifications_on_replaces_id"
    t.index ["subject_type", "subject_id"], name: "idx_on_subject_type_subject_id_89fd1c0005"
  end

  create_table "wsjrdp_document_kinds", force: :cascade do |t|
    t.string "subject_type", default: "Person", null: false
    t.string "key", null: false
    t.string "secondary_key", default: "", null: false
    t.string "label", null: false
    t.text "description", default: "", null: false
    t.string "readable_by", default: [], null: false, array: true
    t.string "writable_by", default: [], null: false, array: true
    t.string "deletable_by", default: [], null: false, array: true
    t.string "content_types", array: true
    t.string "extensions", array: true
    t.integer "max_upload_size_mb"
    t.jsonb "role_rules", default: [], null: false
    t.integer "position", default: 0, null: false
    t.string "people_column_name"
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["people_column_name"], name: "index_wsjrdp_document_kinds_on_people_column_name", unique: true, where: "(people_column_name IS NOT NULL)"
    t.index ["subject_type", "key", "secondary_key"], name: "index_wsjrdp_document_kinds_on_subject_and_keys", unique: true
    t.check_constraint "max_upload_size_mb IS NULL OR max_upload_size_mb > 0", name: "chk_wsjrdp_document_kinds_max_upload_size_mb"
  end

  create_table "wsjrdp_documents", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.datetime "deleted_at"
    t.bigint "subject_id"
    t.string "subject_type", default: "Person"
    t.bigint "author_id"
    t.string "author_type", default: "Person"
    t.string "key", null: false
    t.string "secondary_key", default: "", null: false
    t.string "relative_storage_file_path", null: false
    t.string "filename", null: false
    t.string "content_encoding"
    t.string "content_type", default: "application/octet-stream", null: false
    t.bigint "byte_size"
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false
    t.string "absolute_storage_file_path", null: false
    t.string "status", default: "current", null: false
    t.datetime "superseded_at"
    t.bigint "replaces_id"
    t.integer "key_number", default: 0, null: false
    t.string "key_ref_type"
    t.bigint "key_ref_id"
    t.integer "secondary_key_number", default: 0, null: false
    t.string "secondary_key_ref_type"
    t.bigint "secondary_key_ref_id"
    t.bigint "derived_from_id"
    t.string "derivation_key"
    t.date "document_date"
    t.string "origin", default: "ui", null: false
    t.integer "origin_service_token_id"
    t.string "content_sha256"
    t.string "readable_by", default: ["log"], null: false, array: true
    t.string "writable_by", default: [], null: false, array: true
    t.string "deletable_by", default: [], null: false, array: true
    t.string "file_status", default: "present", null: false
    t.datetime "file_checked_at"
    t.string "retention", default: "permanent", null: false
    t.index ["absolute_storage_file_path"], name: "index_wsjrdp_documents_on_absolute_storage_file_path"
    t.index ["author_type", "author_id"], name: "index_wsjrdp_documents_on_author_type_and_author_id"
    t.index ["content_sha256"], name: "index_wsjrdp_documents_on_content_sha256"
    t.index ["derived_from_id"], name: "index_wsjrdp_documents_on_derived_from_id"
    t.index ["key_ref_type", "key_ref_id"], name: "index_wsjrdp_documents_on_key_ref"
    t.index ["origin_service_token_id"], name: "index_wsjrdp_documents_on_origin_service_token_id"
    t.index ["relative_storage_file_path"], name: "index_wsjrdp_documents_on_relative_storage_file_path", unique: true
    t.index ["replaces_id"], name: "index_wsjrdp_documents_on_replaces_id"
    t.index ["secondary_key_ref_type", "secondary_key_ref_id"], name: "index_wsjrdp_documents_on_secondary_key_ref"
    t.index ["subject_type", "subject_id", "key", "key_number", "secondary_key", "secondary_key_number", "derived_from_id", "derivation_key"], name: "index_wsjrdp_documents_current", unique: true, where: "((status)::text = 'current'::text)", nulls_not_distinct: true
    t.index ["subject_type", "subject_id", "status"], name: "index_wsjrdp_documents_on_subject_and_status"
    t.check_constraint "content_sha256 IS NULL OR content_sha256::text ~ '^[0-9a-f]{64}$'::text", name: "chk_wsjrdp_documents_content_sha256"
    t.check_constraint "derived_from_id IS NULL OR derivation_key IS NOT NULL", name: "chk_wsjrdp_documents_derivation_key"
    t.check_constraint "file_status::text = 'missing'::text OR byte_size IS NOT NULL", name: "chk_wsjrdp_documents_byte_size"
    t.check_constraint "key_number >= 0", name: "chk_wsjrdp_documents_key_number"
    t.check_constraint "secondary_key_number >= 0", name: "chk_wsjrdp_documents_secondary_key_number"
  end

  create_table "wsjrdp_fin_accounts", id: :serial, force: :cascade do |t|
    t.string "account_identification", null: false
    t.integer "opening_balance_cents", null: false
    t.string "opening_balance_currency", null: false
    t.date "opening_balance_date", null: false
    t.string "iban"
    t.string "short_name"
    t.text "description", default: "", null: false
    t.string "owner_name"
    t.string "owner_address"
    t.string "servicer_name"
    t.string "servicer_bic"
    t.string "servicer_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.datetime "deleted_at"
    t.string "status", default: "active", null: false, comment: "active, closed, deleted"
    t.jsonb "additional_info", default: {}
    t.string "transaction_type", default: "WsjrdpCamtTransaction", null: false
    t.string "banking_url"
    t.string "bookkeeping_account_number", comment: "Number of the (DATEV) bookkeeping account this bank account/wallet maps to"
    t.string "bookkeeping_account_type", default: "WsjrdpLedgerAccount", comment: "Polymorphic type for bookkeeping_account_number (default WsjrdpLedgerAccount)"
    t.string "visibility", default: "auto", null: false
    t.integer "position"
    t.string "servicer_short_name", comment: "Short name of the account-servicing institution, for display"
    t.string "account_product", default: "unknown", null: false, comment: "Account product (code list in WsjrdpFinAccount)"
    t.string "top_up_iban"
    t.string "top_up_bic"
    t.string "top_up_purpose"
    t.string "top_up_recipient_name"
    t.uuid "moss_bank_account_uuid", comment: "Moss API bank account `id`; NULL for accounts outside Moss"
    t.uuid "moss_organisation_uuid", comment: "Moss API field `organisationId`"
    t.string "moss_funding_type", comment: "Moss API field `fundingType`: DEBIT or CREDIT"
    t.string "moss_account_status", comment: "Moss API field `accountStatus`: ACTIVE or CLOSED"
    t.string "moss_currency", comment: "Moss API field `currency` (ISO 4217)"
    t.decimal "moss_balance", precision: 20, scale: 3, comment: "Moss API balance `balance.amount`, as last read"
    t.decimal "moss_available_balance", precision: 20, scale: 3, comment: "Moss API balance `availableBalance.amount`, as last read"
    t.datetime "moss_balance_first_seen_at", comment: "When the sync first read the current Moss balance"
    t.datetime "moss_removed_at", comment: "Set when a sync no longer returned the account; cleared when it comes back"
    t.index ["account_identification"], name: "index_wsjrdp_fin_accounts_on_account_identification", unique: true, where: "(deleted_at IS NULL)"
    t.index ["bookkeeping_account_type", "bookkeeping_account_number"], name: "index_wsjrdp_fin_accounts_on_bookkeeping_account"
    t.index ["moss_bank_account_uuid"], name: "index_wsjrdp_fin_accounts_on_moss_bank_account_uuid", unique: true, where: "(moss_bank_account_uuid IS NOT NULL)"
  end

  create_table "wsjrdp_internal_transfers", comment: "Linking internal transfers", force: :cascade do |t|
    t.text "comment", default: "", null: false
    t.jsonb "link_meta", default: {}, null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "wsjrdp_ledger_accounts", comment: "Ledger accounts (Sachkonten)", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "number", null: false
    t.string "name"
    t.string "short_name"
    t.virtual "display_short_name", type: :string, comment: "Generated: short_name, falling back to name, then ''. The one place defining how a short display name is derived.", as: "COALESCE(NULLIF((short_name)::text, ''::text), NULLIF((name)::text, ''::text), ''::text)", stored: true
    t.text "aliases", default: [], null: false, comment: "Hitobito-specific alternative names", array: true
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.string "account_kind", default: "UNKNOWN", null: false, comment: "short code: BANK/TRANSIT/CLEARING/LIABILITY/INCOME/EXPENSE/EQUITY/UNKNOWN"
    t.string "datev_purpose", comment: "DATEV Kontenzweck"
    t.integer "datev_function_type", comment: "DATEV Hauptfunktionstyp (HFTyp), 0 = no Hauptfunktion"
    t.integer "datev_function_number", comment: "DATEV Hauptfunktionsnummer (Funktion); only set for Automatik-/Funktionskonten"
    t.integer "datev_additional_function", comment: "DATEV Zusatzfunktion"
    t.jsonb "other_datev_columns", default: {}, null: false, comment: "Other DATEV-specific columns"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.boolean "is_unit_budget", default: true, null: false, comment: "Flag to indicate if a booking on this account belongs to the budget of a unit"
    t.uuid "moss_uuid", comment: "UUID of the Moss record that owns the number"
    t.string "status", default: "active", null: false, comment: "Where the number shows; set by the Moss sync or by hand"
    t.datetime "datev_seen_at", comment: "Creation time of the last DATEV file that contained the number"
    t.index ["moss_uuid"], name: "index_wsjrdp_ledger_accounts_on_moss_uuid", unique: true, where: "(moss_uuid IS NOT NULL)"
    t.index ["number"], name: "index_wsjrdp_ledger_accounts_on_number", unique: true
    t.check_constraint "number::text ~ '^[A-Za-z0-9]+$'::text OR ascii(number::text) >= 33 AND ascii(number::text) <= 126 AND number::text !~ '^[A-Za-z0-9]'::text", name: "chk_ledger_account_number_format"
  end

  create_table "wsjrdp_mail_templates", comment: "Mails to people: Liquid templates, recipients and sender", force: :cascade do |t|
    t.string "namespace", default: "mails", null: false
    t.string "key", null: false, comment: "Names the template within its namespace"
    t.string "category", comment: "Classification, e.g. deregistration"
    t.string "name", null: false
    t.text "description", default: "", null: false, comment: "Purpose of the mail and when it is sent"
    t.string "body_kind", default: "text", null: false
    t.text "subject", default: "", null: false, comment: "Liquid template"
    t.text "text_body", default: "", null: false, comment: "Liquid template"
    t.text "html_body", default: "", null: false, comment: "Liquid template"
    t.string "signature_kind"
    t.string "recipient_rule", default: "mailing", null: false
    t.string "extra_to", default: [], null: false, comment: "Added to the addresses of the rule", array: true
    t.string "extra_cc", default: [], null: false, comment: "Added to the addresses of the rule", array: true
    t.string "extra_bcc", default: [], null: false, comment: "Added to the addresses of the rule", array: true
    t.string "reply_to", default: [], null: false, comment: "Replaces the addresses of the rule", array: true
    t.string "from", comment: "Replaces the From header of the rule; also Name <address>"
    t.string "mail_from", comment: "SMTP envelope sender; empty: default sender"
    t.string "sent_mailbox", comment: "Address of the mailbox whose Sent folder gets the copy; empty: the one of From; none: no copy"
    t.string "attachments", default: [], null: false, comment: "Documents the app attaches: deregistration_form, deregistration_confirmation. Not attached yet", array: true
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["namespace", "key"], name: "index_wsjrdp_mail_templates_on_namespace_and_key", unique: true
  end

  create_table "wsjrdp_notes", id: :serial, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.datetime "deleted_at"
    t.bigint "subject_id"
    t.string "subject_type"
    t.bigint "author_id"
    t.string "author_type", default: "Person"
    t.string "key", default: "generic", null: false
    t.string "secondary_key", default: "", null: false
    t.text "text"
    t.index ["author_id", "author_type"], name: "index_wsjrdp_notes_on_author_id_and_author_type"
    t.index ["subject_id", "subject_type", "deleted_at", "key", "secondary_key"], name: "idx_on_subject_id_subject_type_deleted_at_key_secon_563e2f683e"
  end

  create_table "wsjrdp_payment_initiations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at"
    t.string "status", default: "planned", null: false, comment: "One of planned, canceled, xml_generated"
    t.string "sepa_schema"
    t.string "message_identification"
    t.integer "number_of_transactions"
    t.bigint "control_sum_cents"
    t.string "initiating_party_name"
    t.string "initiating_party_iban"
    t.string "initiating_party_bic"
    t.jsonb "additional_info", default: {}
    t.bigint "camt52_entry_id"
    t.bigint "camt53_entry_id"
  end

  create_table "wsjrdp_payment_notices", force: :cascade do |t|
    t.string "subject_type", default: "Person", null: false
    t.bigint "subject_id", null: false
    t.string "author_type", default: "Person"
    t.bigint "author_id"
    t.string "ref_type"
    t.bigint "ref_id"
    t.string "status", default: "created", null: false
    t.bigint "replaces_id"
    t.decimal "amount", precision: 20, scale: 3, null: false
    t.decimal "booked_amount", precision: 20, scale: 3, default: "0.0", null: false
    t.string "amount_currency", default: "EUR", null: false
    t.string "payment_code", null: false
    t.string "description", null: false
    t.date "value_date"
    t.string "endtoend_id"
    t.string "cdtr_name"
    t.string "cdtr_iban"
    t.string "cdtr_bic"
    t.string "cdtr_address"
    t.string "dbtr_name"
    t.string "dbtr_iban"
    t.string "dbtr_bic"
    t.string "dbtr_address"
    t.string "email_from"
    t.string "email_to", array: true
    t.string "email_cc", array: true
    t.string "email_bcc", array: true
    t.string "email_reply_to", array: true
    t.bigint "receipt_document_id"
    t.datetime "receipt_created_at"
    t.jsonb "receipt_options", default: {}, null: false
    t.jsonb "receipt_snapshot", default: {}, null: false
    t.datetime "announced_at"
    t.datetime "closed_at"
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.bigint "payment_reference_id"
    t.index ["author_type", "author_id"], name: "index_wsjrdp_payment_notices_on_author"
    t.index ["payment_code"], name: "index_wsjrdp_payment_notices_on_payment_code"
    t.index ["payment_reference_id"], name: "index_wsjrdp_payment_notices_on_payment_reference_id"
    t.index ["receipt_document_id"], name: "index_wsjrdp_payment_notices_on_receipt_document_id"
    t.index ["ref_type", "ref_id"], name: "index_wsjrdp_payment_notices_on_ref"
    t.index ["replaces_id"], name: "index_wsjrdp_payment_notices_on_replaces_id"
    t.index ["status"], name: "index_wsjrdp_payment_notices_on_status"
    t.index ["subject_type", "subject_id"], name: "index_wsjrdp_payment_notices_on_subject"
  end

  create_table "wsjrdp_payment_plans", id: :serial, force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.text "comment", default: "", null: false
    t.string "status"
    t.jsonb "additional_info", default: {}, null: false
    t.string "wsjrdp_role", null: false
    t.boolean "single_payment", null: false
    t.decimal "raw_installments_eur", precision: 20, scale: 3, array: true
    t.string "payment_method", default: "direct_debit", null: false
    t.datetime "deleted_at"
    t.index ["wsjrdp_role", "single_payment", "payment_method"], name: "index_wsjrdp_payment_plans_role_single_payment_method", unique: true, where: "(deleted_at IS NULL)"
  end

  create_table "wsjrdp_payment_references", force: :cascade do |t|
    t.string "payment_code_type", default: "rf", null: false
    t.string "payment_code", null: false
    t.string "codeword", null: false
    t.string "codeword_scheme", default: "crockford_rs", null: false
    t.integer "data_length", default: 8, null: false
    t.integer "parity_length", default: 4, null: false
    t.integer "rs_field_exponent", default: 5, null: false
    t.integer "rs_primitive_polynomial", default: 37, null: false
    t.integer "rs_generator", default: 2, null: false
    t.integer "rs_fcr", default: 1, null: false
    t.string "status", default: "available", null: false
    t.datetime "assigned_at"
    t.string "origin", default: "script", null: false
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.index ["codeword"], name: "index_wsjrdp_payment_references_on_codeword", unique: true
    t.index ["payment_code"], name: "index_wsjrdp_payment_references_on_payment_code", unique: true
    t.index ["status", "id"], name: "index_wsjrdp_payment_references_on_status_and_id"
    t.check_constraint "payment_code_type::text <> 'rf'::text OR \"left\"(payment_code::text, 2) = 'RF'::text AND substr(payment_code::text, 3, 2) ~ '^[0-9]{2}$'::text AND substr(payment_code::text, 5) = codeword::text", name: "chk_wsjrdp_payment_references_rf_form"
  end

  create_table "wsjrdp_personal_accounts", comment: "Personal accounts (Debitoren, Kreditoren)", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "number", null: false
    t.string "name"
    t.string "short_name"
    t.virtual "display_short_name", type: :string, comment: "Generated: short_name, falling back to name, then ''. The one place defining how a short display name is derived.", as: "COALESCE(NULLIF((short_name)::text, ''::text), NULLIF((name)::text, ''::text), ''::text)", stored: true
    t.text "aliases", default: [], null: false, comment: "Hitobito-specific alternative names", array: true
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.string "account_kind", default: "CREDITOR", null: false, comment: "CREDITOR (Kreditor/Lieferant) or DEBITOR (Debitor/Kunde). "
    t.bigint "represented_person_id", comment: "Optional n:1 (<-> people): set when this Debitor/Kreditor represents a real person with a Hitobito account. Hitobito-specific; no import writes it."
    t.string "iban"
    t.string "bic"
    t.string "street", comment: "DATEV Straße (Rechnungsadresse)"
    t.string "address_second_line", comment: "DATEV Adresszusatz (Rechnungsadresse)"
    t.string "post_code", comment: "DATEV Postleitzahl (Rechnungsadresse)"
    t.string "city", comment: "DATEV Ort (Rechnungsadresse)"
    t.string "country", comment: "DATEV Land (Rechnungsadresse)"
    t.string "datev_short_name", comment: "DATEV Kurzbezeichnung (max. 15 chars)"
    t.string "datev_nummer_fremdsystem", comment: "DATEV Nummer Fremdsystem (max. 15 chars) the first 15 characters of the Moss supplier UUID"
    t.jsonb "other_datev_columns", default: {}, null: false, comment: "Other DATEV-specific columns (for a future DATEV Personenkonten-Stammdaten export)"
    t.uuid "moss_uuid", comment: "UUID of the Moss record that owns the number"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future, yet-unknown data (JSONB); empty by default."
    t.boolean "is_unit_budget", default: true, null: false, comment: "Flag to indicate if a booking on this account belongs to the budget of a unit"
    t.jsonb "represented_person_link_meta", default: {}, null: false
    t.string "status", default: "active", null: false, comment: "Where the number shows; set by the Moss sync or by hand"
    t.datetime "datev_seen_at", comment: "Creation time of the last DATEV file that contained the number"
    t.index ["moss_uuid"], name: "index_wsjrdp_personal_accounts_on_moss_uuid", unique: true, where: "(moss_uuid IS NOT NULL)"
    t.index ["number"], name: "index_wsjrdp_personal_accounts_on_number", unique: true
    t.index ["represented_person_id"], name: "index_wsjrdp_personal_accounts_on_represented_person_id"
    t.check_constraint "number::text ~ '^[A-Za-z0-9]+$'::text OR ascii(number::text) >= 33 AND ascii(number::text) <= 126 AND number::text !~ '^[A-Za-z0-9]'::text", name: "chk_personal_account_number_format"
  end

  create_table "wsjrdp_spheres", comment: "tax spheres / cost carriers (synced with both DATEV and Moss)", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "number", null: false, comment: "Moss: cost carrier, DATEV: KOST1 (SKR42), implicit (SKR03)"
    t.string "name"
    t.string "short_name"
    t.decimal "budget_2025", precision: 20, scale: 3, comment: "Budget 2025; NULL = not set"
    t.decimal "budget_2026", precision: 20, scale: 3, comment: "Budget 2026; NULL = not set"
    t.decimal "budget_2027", precision: 20, scale: 3, comment: "Budget 2027; NULL = not set"
    t.decimal "budget_2028", precision: 20, scale: 3, comment: "Budget 2028; NULL = not set"
    t.decimal "explicit_total_budget", precision: 20, scale: 3, comment: "Explicitly set total budget for the whole period; NULL = not set"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.virtual "display_short_name", type: :string, comment: "Generated: short_name, falling back to name, then ''. The one place defining how a short display name is derived.", as: "COALESCE(NULLIF((short_name)::text, ''::text), NULLIF((name)::text, ''::text), ''::text)", stored: true
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.virtual "effective_total_budget", type: :decimal, precision: 20, scale: 3, comment: "Displayed total: yearly sum or explicit_total_budget, whichever is larger in absolute value; generated, not writable", as: "\nCASE\n    WHEN (COALESCE(budget_2025, budget_2026, budget_2027, budget_2028) IS NULL) THEN explicit_total_budget\n    WHEN ((explicit_total_budget IS NULL) OR (abs((((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))) > abs(explicit_total_budget))) THEN (((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))\n    ELSE explicit_total_budget\nEND", stored: true
    t.uuid "moss_uuid", comment: "UUID of the Moss record that owns the number"
    t.string "status", default: "active", null: false, comment: "Where the number shows; set by the Moss sync or by hand"
    t.datetime "datev_seen_at", comment: "Creation time of the last DATEV file that contained the number"
    t.index ["moss_uuid"], name: "index_wsjrdp_spheres_on_moss_uuid", unique: true, where: "(moss_uuid IS NOT NULL)"
    t.index ["number"], name: "index_wsjrdp_spheres_on_number", unique: true
    t.check_constraint "number::text ~ '^[A-Za-z0-9]+$'::text OR ascii(number::text) >= 33 AND ascii(number::text) <= 126 AND number::text !~ '^[A-Za-z0-9]'::text", name: "chk_sphere_number_format"
  end

  create_table "wsjrdp_sub_cost_centers", comment: "Hitobito-owned sub cost centers below a wsjrdp_cost_centers entry, linked by its number", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "updated_at"
    t.string "cost_center_number", null: false, comment: "The cost center this sub cost center belongs to (wsjrdp_cost_centers.number)"
    t.string "number", null: false, comment: "Sub cost center number, unique within its cost center"
    t.string "name"
    t.string "short_name"
    t.text "aliases", default: [], null: false, comment: "Hitobito-specific alternative names", array: true
    t.boolean "delete_without_finance_permission", default: true, null: false
    t.decimal "budget_2025", precision: 20, scale: 3, comment: "Budget 2025; NULL = not set"
    t.decimal "budget_2026", precision: 20, scale: 3, comment: "Budget 2026; NULL = not set"
    t.decimal "budget_2027", precision: 20, scale: 3, comment: "Budget 2027; NULL = not set"
    t.decimal "budget_2028", precision: 20, scale: 3, comment: "Budget 2028; NULL = not set"
    t.decimal "explicit_total_budget", precision: 20, scale: 3, comment: "Explicitly set total budget for the whole period; NULL = not set"
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.virtual "display_short_name", type: :string, comment: "Generated: short_name, falling back to name, then ''. The one place defining how a short display name is derived.", as: "COALESCE(NULLIF((short_name)::text, ''::text), NULLIF((name)::text, ''::text), ''::text)", stored: true
    t.text "description", default: "", null: false
    t.text "comment", default: "", null: false
    t.text "user_comment", default: "", null: false, comment: "Comment visible for users"
    t.virtual "effective_total_budget", type: :decimal, precision: 20, scale: 3, comment: "Displayed total: yearly sum or explicit_total_budget, whichever is larger in absolute value; generated, not writable", as: "\nCASE\n    WHEN (COALESCE(budget_2025, budget_2026, budget_2027, budget_2028) IS NULL) THEN explicit_total_budget\n    WHEN ((explicit_total_budget IS NULL) OR (abs((((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))) > abs(explicit_total_budget))) THEN (((COALESCE(budget_2025, (0)::numeric) + COALESCE(budget_2026, (0)::numeric)) + COALESCE(budget_2027, (0)::numeric)) + COALESCE(budget_2028, (0)::numeric))\n    ELSE explicit_total_budget\nEND", stored: true
    t.string "status", default: "active", null: false, comment: "Where the number shows; set by the Moss sync or by hand"
    t.index ["cost_center_number", "number"], name: "index_wsjrdp_sub_cost_centers_on_cost_center_and_number", unique: true
  end

  create_table "wsjrdp_sync_run_parts", force: :cascade do |t|
    t.bigint "run_id", null: false
    t.string "part_key", null: false
    t.integer "position", null: false
    t.string "status", null: false, comment: "planned, applied, unchanged, stale, failed, skipped"
    t.datetime "fetch_started_at", null: false
    t.datetime "applied_at"
    t.jsonb "plan", default: {}, null: false
    t.string "plan_digest"
    t.jsonb "counts", default: {}, null: false
    t.jsonb "files", default: [], null: false
    t.datetime "files_purged_at"
    t.text "error_message"
    t.jsonb "timings", default: [], null: false
    t.jsonb "stats", default: {}, null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["part_key", "applied_at"], name: "index_wsjrdp_sync_run_parts_on_part_key_and_applied_at"
    t.index ["part_key", "fetch_started_at"], name: "index_wsjrdp_sync_run_parts_on_part_key_and_fetch_started_at"
    t.index ["run_id", "position"], name: "index_wsjrdp_sync_run_parts_on_run_id_and_position", unique: true
    t.index ["run_id"], name: "index_wsjrdp_sync_run_parts_on_run_id"
  end

  create_table "wsjrdp_sync_runs", force: :cascade do |t|
    t.string "source", null: false
    t.string "credential_source", comment: "DB, ENV or YAML"
    t.string "credential_kind"
    t.string "account_key"
    t.bigint "credential_id"
    t.string "selected_parts", default: [], null: false, array: true
    t.string "status", null: false
    t.datetime "started_at", null: false
    t.bigint "started_by_id"
    t.datetime "confirmed_at"
    t.bigint "confirmed_by_id"
    t.datetime "warnings_confirmed_at"
    t.bigint "warnings_confirmed_by_id"
    t.datetime "finished_at"
    t.text "error_message"
    t.jsonb "timings", default: [], null: false
    t.jsonb "stats", default: {}, null: false
    t.jsonb "additional_info", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "lifecycle", default: "temporary", null: false
    t.datetime "progress_deadline_at", comment: "a starting or applying run that has not moved on by then counts as stuck"
    t.index ["confirmed_by_id"], name: "index_wsjrdp_sync_runs_on_confirmed_by_id"
    t.index ["credential_id"], name: "index_wsjrdp_sync_runs_on_credential_id"
    t.index ["started_at"], name: "index_wsjrdp_sync_runs_on_started_at"
    t.index ["started_by_id"], name: "index_wsjrdp_sync_runs_on_started_by_id"
    t.index ["warnings_confirmed_by_id"], name: "index_wsjrdp_sync_runs_on_warnings_confirmed_by_id"
  end

  create_table "wsjrdp_text_blocks", comment: "Texts and Liquid templates to use in other templates", force: :cascade do |t|
    t.string "namespace", default: "texts", null: false
    t.string "key", null: false, comment: "Names the text within its namespace"
    t.bigint "person_id"
    t.string "category", comment: "Classification, e.g. signature"
    t.string "name", null: false
    t.text "description", default: "", null: false, comment: "Purpose and the values the text needs"
    t.string "format", default: "plain", null: false
    t.text "body", default: "", null: false
    t.text "comment", default: "", null: false
    t.jsonb "additional_info", default: {}, null: false, comment: "Reserved for future use"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["namespace", "key"], name: "index_wsjrdp_text_blocks_on_namespace_and_key", unique: true
    t.index ["person_id"], name: "index_wsjrdp_text_blocks_on_person_id"
  end

  add_foreign_key "accounting_entries", "accounting_entries", column: "reversed_by_id"
  add_foreign_key "accounting_entries", "accounting_entries", column: "reverses_id"
  add_foreign_key "accounting_entries", "datev_bookings", on_delete: :nullify
  add_foreign_key "accounting_entries", "moss_bookings", on_delete: :nullify
  add_foreign_key "accounting_entries", "wsjrdp_camt_transactions", column: "camt_transaction_id", on_delete: :nullify
  add_foreign_key "accounting_entries", "wsjrdp_direct_debit_payment_infos", column: "direct_debit_payment_info_id"
  add_foreign_key "accounting_entries", "wsjrdp_direct_debit_pre_notifications", column: "direct_debit_pre_notification_id"
  add_foreign_key "accounting_entries", "wsjrdp_payment_initiations", column: "payment_initiation_id"
  add_foreign_key "accounting_entries", "wsjrdp_payment_notices", column: "payment_notice_id", on_delete: :nullify
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "calendar_tags", "tags", on_delete: :cascade
  add_foreign_key "datev_bookings", "datev_booking_batches", on_delete: :nullify
  add_foreign_key "moss_bank_transactions", "moss_transactions", on_delete: :nullify
  add_foreign_key "moss_bank_transactions", "wsjrdp_fin_accounts", column: "fin_account_id", on_delete: :restrict
  add_foreign_key "moss_bookings", "datev_bookings", column: "expense_datev_booking_id", on_delete: :nullify
  add_foreign_key "moss_bookings", "moss_expenses", on_delete: :cascade
  add_foreign_key "moss_bookings", "moss_transactions", on_delete: :cascade
  add_foreign_key "moss_dimension_items", "people", column: "manager_person_id", on_delete: :nullify
  add_foreign_key "moss_expenses", "moss_transactions", on_delete: :cascade
  add_foreign_key "moss_fees", "moss_bank_transactions", on_delete: :restrict
  add_foreign_key "moss_fees", "moss_transactions", on_delete: :restrict
  add_foreign_key "moss_file_links", "moss_expenses", on_delete: :cascade
  add_foreign_key "moss_file_links", "moss_files", on_delete: :cascade
  add_foreign_key "moss_file_links", "moss_transactions", on_delete: :cascade
  add_foreign_key "moss_transactions", "datev_bookings", column: "clearing_datev_booking_id", on_delete: :nullify
  add_foreign_key "moss_transactions", "wsjrdp_camt_transactions", column: "camt_transaction_id", on_delete: :nullify
  add_foreign_key "moss_transactions", "wsjrdp_internal_transfers", column: "internal_transfer_id", on_delete: :nullify
  add_foreign_key "moss_users", "people", on_delete: :nullify
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_openid_requests", "oauth_access_grants", column: "access_grant_id", on_delete: :cascade
  add_foreign_key "people", "self_registration_reasons"
  add_foreign_key "people", "wsjrdp_payment_plans", column: "wsjrdp_installments_payment_plan_id"
  add_foreign_key "service_tokens", "people", column: "acting_person_id", on_delete: :nullify
  add_foreign_key "subscription_tags", "subscriptions"
  add_foreign_key "subscription_tags", "tags"
  add_foreign_key "wsj27_rdp_fee_rules", "people", column: "activated_by_id", on_delete: :nullify
  add_foreign_key "wsj27_rdp_fee_rules", "people", column: "created_by_id", on_delete: :nullify
  add_foreign_key "wsj27_rdp_fee_rules", "people", column: "deleted_by_id", on_delete: :nullify
  add_foreign_key "wsj27_rdp_fee_rules", "people", column: "updated_by_id", on_delete: :nullify
  add_foreign_key "wsj27_rdp_fee_rules", "wsj27_rdp_fee_rules", column: "prev_rule_id"
  add_foreign_key "wsj27_rdp_fee_rules", "wsjrdp_payment_plans", column: "custom_installments_payment_plan_id"
  add_foreign_key "wsjrdp_camt_transactions", "datev_booking_batches"
  add_foreign_key "wsjrdp_camt_transactions", "datev_bookings", on_delete: :nullify
  add_foreign_key "wsjrdp_camt_transactions", "wsjrdp_direct_debit_payment_infos", column: "direct_debit_payment_info_id", on_delete: :nullify
  add_foreign_key "wsjrdp_camt_transactions", "wsjrdp_direct_debit_pre_notifications", column: "direct_debit_pre_notification_id", on_delete: :nullify
  add_foreign_key "wsjrdp_camt_transactions", "wsjrdp_internal_transfers", column: "internal_transfer_id", on_delete: :nullify
  add_foreign_key "wsjrdp_camt_transactions", "wsjrdp_payment_initiations", column: "payment_initiation_id", on_delete: :nullify
  add_foreign_key "wsjrdp_deregistration_events", "wsjrdp_deregistrations", column: "deregistration_id", on_delete: :cascade
  add_foreign_key "wsjrdp_deregistrations", "wsjrdp_deregistrations", column: "replaces_id", on_delete: :nullify
  add_foreign_key "wsjrdp_deregistrations", "wsjrdp_documents", column: "sent_form_document_id", on_delete: :nullify
  add_foreign_key "wsjrdp_deregistrations", "wsjrdp_documents", column: "signed_form_document_id", on_delete: :nullify
  add_foreign_key "wsjrdp_direct_debit_payment_infos", "wsjrdp_payment_initiations", column: "payment_initiation_id"
  add_foreign_key "wsjrdp_direct_debit_pre_notifications", "wsjrdp_direct_debit_payment_infos", column: "direct_debit_payment_info_id"
  add_foreign_key "wsjrdp_direct_debit_pre_notifications", "wsjrdp_direct_debit_pre_notifications", column: "replaces_id", on_delete: :nullify
  add_foreign_key "wsjrdp_direct_debit_pre_notifications", "wsjrdp_documents", column: "receipt_document_id", on_delete: :nullify
  add_foreign_key "wsjrdp_direct_debit_pre_notifications", "wsjrdp_payment_initiations", column: "payment_initiation_id"
  add_foreign_key "wsjrdp_documents", "service_tokens", column: "origin_service_token_id", on_delete: :nullify
  add_foreign_key "wsjrdp_documents", "wsjrdp_documents", column: "derived_from_id", on_delete: :cascade
  add_foreign_key "wsjrdp_documents", "wsjrdp_documents", column: "replaces_id", on_delete: :nullify
  add_foreign_key "wsjrdp_payment_notices", "wsjrdp_documents", column: "receipt_document_id", on_delete: :nullify
  add_foreign_key "wsjrdp_payment_notices", "wsjrdp_payment_notices", column: "replaces_id", on_delete: :nullify
  add_foreign_key "wsjrdp_payment_notices", "wsjrdp_payment_references", column: "payment_reference_id", on_delete: :restrict
  add_foreign_key "wsjrdp_personal_accounts", "people", column: "represented_person_id"
  add_foreign_key "wsjrdp_sync_run_parts", "wsjrdp_sync_runs", column: "run_id", on_delete: :cascade
  add_foreign_key "wsjrdp_sync_runs", "people", column: "confirmed_by_id", on_delete: :nullify
  add_foreign_key "wsjrdp_sync_runs", "people", column: "started_by_id", on_delete: :nullify
  add_foreign_key "wsjrdp_sync_runs", "people", column: "warnings_confirmed_by_id", on_delete: :nullify
  add_foreign_key "wsjrdp_sync_runs", "wsjrdp_credentials", column: "credential_id", on_delete: :nullify
  add_foreign_key "wsjrdp_text_blocks", "people", on_delete: :nullify
end

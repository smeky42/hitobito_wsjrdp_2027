# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class AddMossApiTablesAndColumns < ActiveRecord::Migration[7.1]
  def change
    change_column_null :moss_transactions, :moss_transaction_uuid, true
    change_column_comment :moss_transactions, :moss_transaction_uuid,
      from: "First seen CSV Transaction ID (card + balance exports); every id seen is in all_moss_transaction_uuids",
      to: "First seen CSV Transaction ID (card + balance exports); every id seen is in " \
        "all_moss_transaction_uuids; NULL for an invoice or reimbursement the wallet has not paid"
    change_column_comment :moss_transactions, :fin_account_id,
      from: "The Moss wallet",
      to: "The Moss wallet; NULL unless the wallet paid"

    add_column :moss_transactions, :moss_status, :string,
      comment: "API field `status`: DRAFT, SUBMITTED, REVIEWED, APPROVED, COMPLETED, REJECTED, ..."
    add_column :moss_transactions, :payment_status, :string,
      comment: "API field `expenseMetadata.paymentStatus`: NOT_PAID, IN_EXECUTION, COMPLETED, ..."
    add_column :moss_transactions, :payment_channel, :string,
      comment: "API field `expenseMetadata.paymentChannel`: WALLET, MANUAL, SEPA_FILE, ...; cards: CARD, APPLE_PAY, ..."
    add_column :moss_transactions, :export_status, :string,
      comment: "API field `exportMetadata.exportStatus`"
    add_column :moss_transactions, :expense_subtype, :string,
      comment: "API field `expenseSubType`"
    add_column :moss_transactions, :receipt_status, :string,
      comment: "API field `expenseMetadata.receiptStatus` (cards)"
    add_column :moss_transactions, :einvoice_compliance_status, :string,
      comment: "API field `expenseMetadata.einvoiceEn16931ComplianceStatus` (invoices), `einvoiceComplianceStatus` (cards)"
    add_column :moss_transactions, :created_by_moss_user_uuid, :uuid,
      comment: "API field `createdBy` (moss_users.moss_user_uuid)"
    add_column :moss_transactions, :payment_recipient_type, :string,
      comment: "API field `expenseMetadata.paymentRecipientType` (reimbursements): USER or SUPPLIER_ACCOUNT"
    add_column :moss_transactions, :payment_recipient_uuid, :uuid,
      comment: "API field `expenseMetadata.paymentRecipientId`: a user or a supplier, see payment_recipient_type"
    add_column :moss_transactions, :moss_supplier_uuid, :uuid,
      comment: "API field `supplierId` (moss_suppliers.moss_supplier_uuid)"
    add_column :moss_transactions, :moss_card_uuid, :uuid,
      comment: "API field `expenseMetadata.cardId` (cards)"
    add_column :moss_transactions, :moss_purchase_request_uuids, :uuid, array: true, default: [], null: false,
      comment: "API field `expenseMetadata.linkedPurchaseRequestIds` (invoices)"
    add_column :moss_transactions, :valuation_base_amount, :decimal, precision: 20, scale: 3,
      comment: "API field `homeAmount.amount`, negative = expense; for a foreign invoice the value before the payment"
    add_column :moss_transactions, :card_paid_at, :datetime,
      comment: "API field `expenseMetadata.userTransactionTime` (cards)"
    add_column :moss_transactions, :moss_created_at, :datetime,
      comment: "API field `createTime`"
    add_column :moss_transactions, :moss_updated_at, :datetime,
      comment: "API field `updateTime`"
    add_column :moss_transactions, :last_seen_at, :datetime,
      comment: "Last sync that returned the row"
    add_column :moss_transactions, :moss_removed_at, :datetime,
      comment: "Set when a sync no longer returned the row; cleared when it comes back"

    change_column_null :moss_expenses, :moss_expense_uuid, true
    change_column_comment :moss_expenses, :moss_expense_uuid,
      from: "CSV Unique Expense ID (reimbursement export); card, invoice and top-up shells: " \
        "the transaction's moss_object_uuid",
      to: "CSV Unique Expense ID (reimbursement export), NULL while only the API knows the expense; " \
        "card, invoice and top-up shells: the transaction's moss_object_uuid"
    add_column :moss_expenses, :self_issued_receipt, :boolean,
      comment: "API field `lines.expenseMetadata.selfIssuedReceipt` (reimbursements)"

    add_column :moss_bookings, :moss_line_uuid, :uuid,
      comment: "API field `lines.id`; Moss can replace it, so it is not a key"
    add_column :moss_bookings, :expense_subtype, :string,
      comment: "API field `lines.expenseSubType`"
    add_column :moss_bookings, :transaction_currency, :string,
      comment: "API field `lines.amount.currency`: the currency of signed_transaction_amount"
    add_column :moss_bookings, :valuation_base_amount, :decimal, precision: 20, scale: 3,
      comment: "API field `lines.homeAmount.amount`, negative = expense; for a foreign invoice the value before the payment"
    add_column :moss_bookings, :gross_percentage, :decimal, precision: 7, scale: 2,
      comment: "API field `lines.grossPercentage`: the share of the booking in its expense"
    add_column :moss_bookings, :moss_created_at, :datetime,
      comment: "API field `lines.createTime`; new when Moss replaces the line"
    add_column :moss_bookings, :moss_updated_at, :datetime,
      comment: "API field `lines.updateTime`"
    add_column :moss_bookings, :dimension_items, :jsonb, default: {}, null: false,
      comment: "API field `lines.dimensions` without cost center and sphere: {moss_dimension_uuid: moss_dimension_item_uuid}"
    add_check_constraint :moss_bookings,
      "jsonb_typeof(dimension_items) = 'object'",
      name: "chk_moss_bookings_dimension_items"

    create_table :moss_bank_transactions,
      comment: "Movements of the Moss wallet (API /v1/bank-transactions); their sum is the balance" do |t|
      t.uuid :moss_bank_transaction_uuid, null: false, comment: "API field `id`"
      t.uuid :moss_organisation_uuid, default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a",
        comment: "API field `organisationId`"
      t.uuid :moss_bank_account_uuid, comment: "API field `bankAccountId`"
      t.references :fin_account, foreign_key: {to_table: :wsjrdp_fin_accounts, on_delete: :restrict},
        comment: "The wallet, found by moss_bank_account_uuid"
      t.string :bank_transaction_type, null: false,
        comment: "API field `transactionType`: CARD, PAYOUT, TOP_UP, WITHDRAWAL, REPAYMENT"
      t.decimal :signed_base_amount, precision: 20, scale: 3, null: false,
        comment: "API field `amount.amount`, fees included; negative = the wallet paid"
      t.virtual :base_amount, type: :decimal, precision: 20, scale: 3, stored: true,
        as: "abs(signed_base_amount)"
      t.virtual :debit_credit, type: :string, stored: true,
        as: "CASE WHEN signed_base_amount > 0 THEN 'C'::text ELSE 'D'::text END"
      t.string :base_currency, null: false, default: "EUR", comment: "API field `amount.currency`"
      t.decimal :fees_base_amount, precision: 20, scale: 3, null: false, default: 0,
        comment: "Sum of the fees inside signed_base_amount; negative = the wallet paid"
      t.date :booking_date, null: false, comment: "API field `bookingDate`"
      t.date :value_date, comment: "API field `valueDate`"
      t.string :counterparty, comment: "API field `counterparty`"
      t.string :purpose, comment: "API field `purpose`"
      t.references :moss_transaction, foreign_key: {on_delete: :nullify},
        comment: "The Moss transaction this movement pays; NULL while none is found"
      t.jsonb :moss_transaction_link_meta, default: {}, null: false,
        comment: "Provenance of moss_transaction_id (doc/fin/recon_linking.md)"
      t.jsonb :other_moss_columns, default: {}, null: false, comment: "API fields without a column, by their API path"
      t.datetime :last_seen_at, comment: "Last sync that returned the row"
      t.datetime :moss_removed_at, comment: "Set when a sync no longer returned the row; cleared when it comes back"
      t.text :comment, default: "", null: false, comment: "Hitobito's own note on the row"
      t.jsonb :additional_info, default: {}, null: false
      t.timestamps

      t.index :moss_bank_transaction_uuid, unique: true
      t.index :booking_date
      t.check_constraint "base_currency = 'EUR'", name: "chk_moss_bank_transactions_base_currency"
    end

    create_table :moss_fees, comment: "Fees of Moss: one row for each fee of a card payment or a payout" do |t|
      t.references :moss_transaction, foreign_key: {on_delete: :restrict},
        comment: "NULL while the bank transaction has no Moss transaction"
      t.references :moss_bank_transaction, foreign_key: {on_delete: :restrict},
        comment: "NULL while only the Moss expense is known"
      t.string :fee_type, null: false, comment: "API field `fees.feeType` or `lines.expenseType`: FX_FEE, PAYMENT_FEE"
      t.decimal :signed_base_amount, precision: 20, scale: 3, null: false,
        comment: "API field `fees.amount.amount`; negative = the wallet paid"
      t.virtual :base_amount, type: :decimal, precision: 20, scale: 3, stored: true,
        as: "abs(signed_base_amount)"
      t.string :base_currency, null: false, default: "EUR", comment: "API field `fees.amount.currency`"
      t.boolean :included_in_transaction, null: false,
        comment: "true: part of moss_transactions.signed_total_base_amount (cards); false: on top of it (payouts)"
      t.uuid :moss_bank_fee_uuid, comment: "API field `fees.id` of the bank transaction"
      t.uuid :moss_line_uuid, comment: "API field `lines.id` of the FX_FEE line; Moss can replace it"
      t.string :posting_text, default: "", null: false, comment: "API field `lines.bookingText` of the FX_FEE line"
      t.jsonb :other_moss_columns, default: {}, null: false, comment: "API fields without a column, by their API path"
      t.datetime :moss_created_at, comment: "API field `lines.createTime` of the FX_FEE line"
      t.datetime :moss_updated_at, comment: "API field `lines.updateTime` of the FX_FEE line"
      t.datetime :last_seen_at, comment: "Last sync that returned the row"
      t.datetime :moss_removed_at, comment: "Set when a sync no longer returned the row; cleared when it comes back"
      t.text :comment, default: "", null: false, comment: "Hitobito's own note on the row"
      t.jsonb :additional_info, default: {}, null: false
      t.timestamps

      t.index :moss_line_uuid, unique: true
      t.index :moss_bank_fee_uuid, unique: true
      t.check_constraint "base_currency = 'EUR'", name: "chk_moss_fees_base_currency"
    end

    create_table :moss_files, comment: "Receipts in Moss (API /v1/files), without their contents" do |t|
      t.uuid :moss_file_uuid, null: false, comment: "API field `id`"
      t.uuid :moss_organisation_uuid, default: "ee55d234-7890-4bd2-8617-5f2f4c1d605a",
        comment: "API field `organisationId`"
      t.string :name, comment: "API field `name`"
      t.string :original_name, comment: "API field `originalName`"
      t.bigint :size_bytes, comment: "API field `size`"
      t.datetime :moss_created_at, comment: "API field `createTime`"
      t.jsonb :other_moss_columns, default: {}, null: false, comment: "API fields without a column, by their API path"
      t.datetime :last_seen_at, comment: "Last sync that returned the row"
      t.datetime :moss_removed_at, comment: "Set when a sync no longer returned the row; cleared when it comes back"
      t.text :comment, default: "", null: false, comment: "Hitobito's own note on the row"
      t.jsonb :additional_info, default: {}, null: false
      t.timestamps

      t.index :moss_file_uuid, unique: true
    end

    create_table :moss_file_links, comment: "Owners of the Moss files (API field `linkedResources`)" do |t|
      t.references :moss_file, null: false, index: false, foreign_key: {on_delete: :cascade}
      t.references :moss_transaction, null: false, foreign_key: {on_delete: :cascade}
      t.references :moss_expense, foreign_key: {on_delete: :cascade},
        comment: "The expense of a reimbursement; NULL if the file belongs to the whole transaction"
      t.datetime :last_seen_at, comment: "Last sync that returned the row"
      t.datetime :moss_removed_at, comment: "Set when a sync no longer returned the row; cleared when it comes back"
      t.text :comment, default: "", null: false, comment: "Hitobito's own note on the row"
      t.jsonb :additional_info, default: {}, null: false
      t.timestamps

      t.index [:moss_file_id, :moss_transaction_id], unique: true, where: "moss_expense_id IS NULL",
        name: "index_moss_file_links_on_file_and_transaction"
      t.index [:moss_file_id, :moss_expense_id], unique: true, where: "moss_expense_id IS NOT NULL",
        name: "index_moss_file_links_on_file_and_expense"
    end
  end
end

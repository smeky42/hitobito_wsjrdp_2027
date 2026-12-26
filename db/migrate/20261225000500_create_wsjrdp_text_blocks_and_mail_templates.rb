# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

class CreateWsjrdpTextBlocksAndMailTemplates < ActiveRecord::Migration[7.1]
  def change
    create_table :wsjrdp_text_blocks, comment: "Texts and Liquid templates to use in other templates" do |t|
      t.string :namespace, null: false, default: "texts"
      t.string :key, null: false, comment: "Names the text within its namespace"
      t.references :person, null: true, index: true, foreign_key: {to_table: :people, on_delete: :nullify}
      t.string :category, null: true, comment: "Classification, e.g. signature"
      t.string :name, null: false
      t.text :description, null: false, default: "", comment: "Purpose and the values the text needs"
      t.string :format, null: false, default: "plain"  # plain, liquid
      t.text :body, null: false, default: ""
      t.text :comment, null: false, default: ""
      t.jsonb :additional_info, null: false, default: {}, comment: "Reserved for future use"
      t.timestamps
    end
    add_index :wsjrdp_text_blocks, [:namespace, :key], unique: true

    create_table :wsjrdp_mail_templates, comment: "Mails to people: Liquid templates, recipients and sender" do |t|
      t.string :namespace, null: false, default: "mails"
      t.string :key, null: false, comment: "Names the template within its namespace"
      t.string :category, null: true, comment: "Classification, e.g. deregistration"
      t.string :name, null: false
      t.text :description, null: false, default: "", comment: "Purpose of the mail and when it is sent"
      t.string :body_kind, null: false, default: "text"  # text, html, html_auto_text, html_text
      t.text :subject, null: false, default: "", comment: "Liquid template"
      t.text :text_body, null: false, default: "", comment: "Liquid template"
      t.text :html_body, null: false, default: "", comment: "Liquid template"
      t.string :signature_kind, null: true
      t.string :recipient_rule, null: false, default: "mailing"  # mailing, ...
      t.string :extra_to, null: false, array: true, default: [], comment: "Added to the addresses of the rule"
      t.string :extra_cc, null: false, array: true, default: [], comment: "Added to the addresses of the rule"
      t.string :extra_bcc, null: false, array: true, default: [], comment: "Added to the addresses of the rule"
      t.string :reply_to, null: false, array: true, default: [], comment: "Replaces the addresses of the rule"
      t.string :from, null: true, comment: "Replaces the From header of the rule; also Name <address>"
      t.string :mail_from, null: true, comment: "SMTP envelope sender; empty: default sender"
      t.string :sent_mailbox, null: true,
        comment: "Address of the mailbox whose Sent folder gets the copy; empty: the one of From; none: no copy"
      t.string :attachments, null: false, array: true, default: [],
        comment: "Documents the app attaches: deregistration_form, deregistration_confirmation. Not attached yet"
      t.text :comment, null: false, default: ""
      t.jsonb :additional_info, null: false, default: {}, comment: "Reserved for future use"
      t.timestamps
    end
    add_index :wsjrdp_mail_templates, [:namespace, :key], unique: true
  end
end

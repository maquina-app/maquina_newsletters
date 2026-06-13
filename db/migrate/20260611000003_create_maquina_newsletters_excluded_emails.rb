# frozen_string_literal: true

class CreateMaquinaNewslettersExcludedEmails < ActiveRecord::Migration[8.1]
  def change
    create_table :maquina_newsletters_excluded_emails do |t|
      t.string :email, null: false

      t.timestamps
    end

    add_index :maquina_newsletters_excluded_emails, :email, unique: true
  end
end

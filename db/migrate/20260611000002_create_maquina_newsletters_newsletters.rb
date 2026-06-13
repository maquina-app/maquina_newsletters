# frozen_string_literal: true

class CreateMaquinaNewslettersNewsletters < ActiveRecord::Migration[8.1]
  def change
    create_table :maquina_newsletters_newsletters do |t|
      t.string   :subject,           null: false
      t.string   :status,            null: false, default: "draft"
      t.datetime :scheduled_at
      t.integer  :batch_size,        null: false, default: 0
      t.integer  :recipients_count
      t.datetime :sent_at
      t.timestamps
    end

    add_index :maquina_newsletters_newsletters, :status
    add_index :maquina_newsletters_newsletters, :scheduled_at
  end
end

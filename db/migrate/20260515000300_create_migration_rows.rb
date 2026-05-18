class CreateMigrationRows < ActiveRecord::Migration[7.1]
  def change
    create_table :migration_rows do |t|
      t.references :migration_run, null: false, foreign_key: true
      t.references :patient, foreign_key: true
      t.integer :row_number, null: false
      t.string :status, null: false
      t.string :action, null: false
      t.string :health_identifier
      t.string :health_identifier_province
      t.json :raw_data, null: false, default: {}
      t.json :warnings, null: false, default: []
      t.json :error_messages, null: false, default: []

      t.timestamps
    end

    add_index :migration_rows, %i[migration_run_id row_number], unique: true
    add_index :migration_rows, :status
    add_index :migration_rows, %i[health_identifier health_identifier_province]
  end
end

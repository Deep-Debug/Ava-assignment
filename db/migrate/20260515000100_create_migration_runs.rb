class CreateMigrationRuns < ActiveRecord::Migration[7.1]
  def change
    create_table :migration_runs do |t|
      t.string :filename, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :started_at
      t.datetime :completed_at
      t.integer :duration_ms
      t.integer :total_rows, null: false, default: 0
      t.integer :imported_count, null: false, default: 0
      t.integer :created_count, null: false, default: 0
      t.integer :updated_count, null: false, default: 0
      t.integer :unchanged_count, null: false, default: 0
      t.integer :skipped_count, null: false, default: 0
      t.integer :failed_count, null: false, default: 0
      t.integer :duplicate_key_count, null: false, default: 0
      t.integer :rows_with_warnings_count, null: false, default: 0
      t.json :stats, null: false, default: {}

      t.timestamps
    end

    add_index :migration_runs, :status
    add_index :migration_runs, :created_at
  end
end

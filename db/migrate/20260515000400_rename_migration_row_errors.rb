class RenameMigrationRowErrors < ActiveRecord::Migration[7.1]
  def change
    return unless column_exists?(:migration_rows, :errors)

    rename_column :migration_rows, :errors, :error_messages
  end
end

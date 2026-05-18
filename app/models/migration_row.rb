class MigrationRow < ApplicationRecord
  belongs_to :migration_run
  belongs_to :patient, optional: true

  enum :status, {
    imported: "imported",
    skipped: "skipped",
    failed: "failed"
  }

  enum :action, {
    created: "created",
    updated: "updated",
    unchanged: "unchanged",
    skipped_row: "skipped_row",
    failed_row: "failed_row"
  }, prefix: true
end

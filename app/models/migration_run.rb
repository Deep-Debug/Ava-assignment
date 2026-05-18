class MigrationRun < ApplicationRecord
  has_many :migration_rows, dependent: :destroy
  has_many :patients, foreign_key: :last_migration_run_id, dependent: :nullify

  enum :status, {
    pending: "pending",
    running: "running",
    completed: "completed",
    failed: "failed"
  }, default: "pending"

  scope :recent, -> { order(created_at: :desc) }

  def mark_completed!(stats)
    finish_time = Time.current

    update!(
      status: :completed,
      completed_at: finish_time,
      duration_ms: ((finish_time - started_at) * 1000).round,
      total_rows: stats.fetch(:total_rows, 0),
      imported_count: stats.fetch(:imported_count, 0),
      created_count: stats.fetch(:created_count, 0),
      updated_count: stats.fetch(:updated_count, 0),
      unchanged_count: stats.fetch(:unchanged_count, 0),
      skipped_count: stats.fetch(:skipped_count, 0),
      failed_count: stats.fetch(:failed_count, 0),
      duplicate_key_count: stats.fetch(:duplicate_key_count, 0),
      rows_with_warnings_count: stats.fetch(:rows_with_warnings_count, 0),
      stats: stats
    )
  end

  def mark_failed!(message)
    finish_time = Time.current

    update!(
      status: :failed,
      completed_at: finish_time,
      duration_ms: started_at ? ((finish_time - started_at) * 1000).round : nil,
      stats: (stats || {}).merge("failure" => message)
    )
  end
end

class MigrationRunsController < ApplicationController
  def index
    @migration_runs = MigrationRun.recent
  end

  def show
    @migration_run = MigrationRun.includes(:migration_rows).find(params[:id])
    @rows = @migration_run.migration_rows.order(:row_number)
  end

  def create
    uploaded_file = params[:csv_file]

    unless uploaded_file.present?
      redirect_to root_path, alert: "Choose a CSV file before starting a migration."
      return
    end

    migration_run = MigrationRun.create!(
      filename: uploaded_file.original_filename,
      status: :running,
      started_at: Time.current
    )

    PatientCsvImporter.new(migration_run:, io: uploaded_file.tempfile).call

    redirect_to migration_run_path(migration_run), notice: "Migration completed."
  rescue PatientCsvImporter::ImportError => e
    migration_run&.mark_failed!(e.message)
    redirect_to root_path, alert: "Migration failed: #{e.message}"
  rescue StandardError => e
    migration_run&.mark_failed!(e.message)
    raise
  end
end

require "test_helper"
require "stringio"

class PatientCsvImporterTest < ActiveSupport::TestCase
  CSV_HEADERS = "health identifier,health identifier province,first name,last name,middle name,phone,email,address 1,address 2,address province,address city,address postal code,date of birth,sex"

  test "imports patients idempotently by health identifier and province" do
    csv = <<~CSV
      #{CSV_HEADERS}
      123,Alberta,Jane,Smith,,604-555-4567,JANE.SMITH@example.com,1 Main St,,AB,Calgary,T2P 1M9,1982-07-18,F
    CSV

    first_run = run_import(csv)
    second_run = run_import(csv)

    assert_equal 1, Patient.count
    assert_equal 1, first_run.created_count
    assert_equal 1, second_run.unchanged_count
    assert_equal "AB", Patient.first.health_identifier_province
    assert_equal "jane.smith@example.com", Patient.first.email
    assert_equal "6045554567", Patient.first.phone
  end

  test "skips patients without a usable natural key" do
    csv = <<~CSV
      #{CSV_HEADERS}
      unknown,Alberta,John,Doe,,416-555-0123,john@example.com,1 Main St,,AB,Calgary,T2P1M9,1982-07-18,M
    CSV

    run = run_import(csv)

    assert_equal 0, Patient.count
    assert_equal 1, run.skipped_count
    assert_equal ["Health identifier is missing or unknown."], run.migration_rows.first.error_messages
  end

  test "imports demographic row with warnings for non-critical invalid data" do
    csv = <<~CSV
      #{CSV_HEADERS}
      456,AB,Pat,Lee,,bad-phone,not-an-email,,,AB,Calgary,,1982-28-99,X
    CSV

    run = run_import(csv)
    patient = Patient.first

    assert_equal 1, Patient.count
    assert_nil patient.email
    assert_nil patient.phone
    assert_nil patient.date_of_birth
    assert_equal "U", patient.sex
    assert_equal 1, run.rows_with_warnings_count
    assert_includes run.migration_rows.first.warnings, "Invalid date of birth was omitted."
  end

  private

  def run_import(csv)
    run = MigrationRun.create!(filename: "patients.csv", status: :running, started_at: Time.current)
    PatientCsvImporter.new(migration_run: run, io: StringIO.new(csv)).call
  end
end

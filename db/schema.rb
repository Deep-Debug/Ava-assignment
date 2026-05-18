# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_05_15_000400) do
  create_table "migration_rows", force: :cascade do |t|
    t.integer "migration_run_id", null: false
    t.integer "patient_id"
    t.integer "row_number", null: false
    t.string "status", null: false
    t.string "action", null: false
    t.string "health_identifier"
    t.string "health_identifier_province"
    t.json "raw_data", default: {}, null: false
    t.json "warnings", default: [], null: false
    t.json "error_messages", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["health_identifier", "health_identifier_province"], name: "index_migration_rows_on_health_identifier_and_province"
    t.index ["migration_run_id", "row_number"], name: "index_migration_rows_on_migration_run_id_and_row_number", unique: true
    t.index ["migration_run_id"], name: "index_migration_rows_on_migration_run_id"
    t.index ["patient_id"], name: "index_migration_rows_on_patient_id"
    t.index ["status"], name: "index_migration_rows_on_status"
  end

  create_table "migration_runs", force: :cascade do |t|
    t.string "filename", null: false
    t.string "status", default: "pending", null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.integer "duration_ms"
    t.integer "total_rows", default: 0, null: false
    t.integer "imported_count", default: 0, null: false
    t.integer "created_count", default: 0, null: false
    t.integer "updated_count", default: 0, null: false
    t.integer "unchanged_count", default: 0, null: false
    t.integer "skipped_count", default: 0, null: false
    t.integer "failed_count", default: 0, null: false
    t.integer "duplicate_key_count", default: 0, null: false
    t.integer "rows_with_warnings_count", default: 0, null: false
    t.json "stats", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_migration_runs_on_created_at"
    t.index ["status"], name: "index_migration_runs_on_status"
  end

  create_table "patients", force: :cascade do |t|
    t.string "health_identifier", null: false
    t.string "health_identifier_province", null: false
    t.string "health_identifier_province_raw"
    t.string "first_name"
    t.string "last_name"
    t.string "middle_name"
    t.string "phone"
    t.string "email"
    t.string "address_line_1"
    t.string "address_line_2"
    t.string "address_province"
    t.string "address_city"
    t.string "address_postal_code"
    t.date "date_of_birth"
    t.string "sex"
    t.integer "last_migration_run_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_patients_on_email"
    t.index ["health_identifier", "health_identifier_province"], name: "index_patients_on_health_identifier_and_province", unique: true
    t.index ["last_migration_run_id"], name: "index_patients_on_last_migration_run_id"
  end

  add_foreign_key "migration_rows", "migration_runs"
  add_foreign_key "migration_rows", "patients"
  add_foreign_key "patients", "migration_runs", column: "last_migration_run_id"
end

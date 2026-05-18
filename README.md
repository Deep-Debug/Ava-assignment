# Ava Patient Demographics Migration

This is a small Ruby on Rails application for importing patient demographic CSV files into a relational database and reviewing the results of each import.

The main goals are:

- Accept a patient demographics CSV through a web interface.
- Store valid patients in a relational database.
- Keep each import idempotent.
- Show migration statistics and row-level warnings/errors.
- Make the data cleanup rules easy to review and discuss.

The app is intentionally modest on the frontend. The focus is the migration workflow, the data model, and the importer behavior.

## Requirements

- Ruby 3.2 or newer
- Bundler
- SQLite for local development

## Setup

From the project root:

```bash
bundle install
bin/rails db:setup
bin/rails server
```

On Windows, use:

```bash
ruby bin/rails db:setup
ruby bin/rails server
```

Then open:

```text
http://localhost:3000
```

Upload the provided Health For You Clinic patient demographics CSV, or one of the example files in `sample_csvs/`.

## Running Tests

```bash
bundle exec rails test
```

## What The App Does

- Provides a CSV upload form.
- Creates a `MigrationRun` record for every upload.
- Parses, cleans, and validates each CSV row.
- Stores canonical patient records in `patients`.
- Stores one audit record per CSV row in `migration_rows`.
- Shows migration statistics for each upload.
- Shows row-level warnings and errors.
- Includes a read-only patients table view so reviewers can see what was inserted.
- Includes an empty-patients-table button for local demo retesting.

## Idempotency

A patient is identified by:

```text
health identifier + health identifier province
```

The database enforces this with a unique index on:

```text
patients.health_identifier
patients.health_identifier_province
```

During import, the app uses that key to find or initialize a patient. Uploading the same CSV repeatedly does not create duplicate patients. Existing patients are only updated when the cleaned incoming values differ from what is already stored.

## Data Cleanup Rules

The importer treats identity fields more strictly than demographic/contact fields.

Rows are skipped when:

- Health identifier is blank or an unknown-like value.
- Health identifier province is blank or cannot be normalized.

Rows are imported with warnings when:

- Date of birth is invalid. The patient imports, but `date_of_birth` is stored as `nil`.
- Email is invalid. The patient imports, but `email` is stored as `nil`.
- Phone is invalid. The patient imports, but `phone` is stored as `nil`.
- Sex is unrecognized. The patient imports with `sex` stored as `U`.
- Address line 1 or postal code is missing.
- A duplicate natural key appears within the same file.

Other cleanup:

- `unknown`, `unkown`, `n/a`, `na`, `null`, `none`, and blank strings are treated as missing.
- Province names and abbreviations are normalized to Canadian province/territory codes.
- Emails are lowercased.
- Phone numbers are stored as ten digits when they can be normalized.
- Postal codes are uppercased and stored without spaces.

## Migration Reports

Each report shows:

- Total rows processed
- Patients imported
- Patients created
- Patients updated
- Patients unchanged
- Rows skipped
- Rows failed
- Rows with warnings
- Duplicate keys found
- Migration duration

The row audit table shows the status, action, patient key, warnings, and errors for every CSV row.

## Deployment Notes

The app uses SQLite locally. For a proper shared environment, PostgreSQL is preferred. The project includes Render-oriented configuration:

- `render.yaml`
- `bin/render-build.sh`
- PostgreSQL support through the `pg` gem

For a temporary Render demo without Postgres, the app can fall back to SQLite. That is useful for quick review, but data may disappear on restart or redeploy because the filesystem is ephemeral.

Manual Render Web Service settings:

```text
Build Command: bash ./bin/render-build.sh
Start Command: bundle exec puma -C config/puma.rb
```

Environment variables for a temporary demo:

```text
RAILS_ENV=production
RAILS_SERVE_STATIC_FILES=true
RAILS_LOG_TO_STDOUT=true
SECRET_KEY_BASE_DUMMY=true
```

Do not upload real patient information to a public deployment unless authentication, authorization, retention, privacy, and compliance controls are in place.

## Useful Files

- `app/services/patient_csv_importer.rb` - CSV parsing, cleanup, idempotent upsert logic, and statistics.
- `app/models/patient.rb` - canonical patient record.
- `app/models/migration_run.rb` - one upload/import attempt and summary counters.
- `app/models/migration_row.rb` - row-level audit log.
- `app/controllers/migration_runs_controller.rb` - upload and report flow.
- `app/controllers/patients_controller.rb` - read-only patients table and local reset helper.
- `sample_csvs/` - extra CSVs for testing validation behavior.
- `DESIGN.md` - design overview and tradeoffs.

# Design Overview

## Context

Clinics often have patient demographics in an existing medical record system before moving to Ava. This app models a small part of that migration process: taking a clinic-provided CSV, cleaning the data enough to be useful, storing valid patients, and reporting what happened.

I treated the assignment as a data migration tool rather than a generic CSV uploader. That means the app prioritizes repeatability, auditability, and clear handling of messy data.

## Main Workflow

The user uploads a CSV through the web interface. The app creates a migration run, parses the file row by row, normalizes values, validates the patient identity, and upserts valid patients into the `patients` table.

Every row gets an audit record, even if the patient is skipped. That makes the report useful when someone asks, "What happened to this patient?"

## Data Model

### Patients

`patients` is the canonical table. It contains the cleaned patient demographic values used by the app after import.

The natural key is:

```text
health_identifier + health_identifier_province
```

I used this key because the assignment states that this combination can identify a patient. The database also has a unique index on this pair, so duplicate prevention is enforced below the application layer.

### Migration Runs

`migration_runs` represents one uploaded file. It stores the filename, status, start/completion times, duration, and summary counters.

This makes each import independently reviewable. It also allows repeated uploads to be compared, which is helpful when validating idempotency.

### Migration Rows

`migration_rows` stores one record per CSV row. It includes:

- CSV row number
- action taken
- status
- patient key
- raw row data
- warnings
- errors
- linked patient when one was imported

I chose to keep row-level audit data because migration work is rarely perfectly clean. Aggregate counts are helpful, but they are not enough for investigation.

## Idempotency

The importer uses the patient natural key to find an existing patient before inserting anything new.

If no patient exists, the row creates one.

If a patient exists and the cleaned values differ, the row updates it.

If a patient exists and the cleaned values are the same, the row is counted as unchanged.

This means uploading the same file multiple times produces the same final patient table. The migration history grows, but the canonical patient table does not accumulate duplicates.

## Data Cleanup Philosophy

The importer is strict about identity and tolerant about demographics.

If the app cannot identify the patient, it skips the row. Importing a row without a reliable key would make future reruns unsafe.

If a non-identity field is invalid, the row can still import. The bad field is omitted or normalized, and the issue is shown as a warning.

Examples:

- Bad email: import the patient, store `email` as `nil`, show a warning.
- Bad phone: import the patient, store `phone` as `nil`, show a warning.
- Bad date of birth: import the patient, store `date_of_birth` as `nil`, show a warning.
- Unknown sex: import the patient, store `sex` as `U`, show a warning.
- Invalid health identifier province: skip the row, because province is part of the patient identity.

This approach preserves as much usable data as possible without weakening the matching rules.

## Reporting

For each migration, the report shows:

- total rows
- imported patients
- created patients
- updated patients
- unchanged patients
- skipped rows
- failed rows
- rows with warnings
- duplicate keys
- duration

The report also shows each row's warnings and errors. This is important because a migration specialist needs to explain not just how many rows were imported, but why specific rows were changed, skipped, or imported with caveats.

## UI Choices

The UI is deliberately simple. It includes:

- upload form
- migration history
- migration report
- row audit table
- read-only patients table
- empty-patients-table button for local retesting

The patients table is included to make demos easier. It gives reviewers a direct view of the canonical records created by the migration.

The empty-table button is meant for local testing and demos. In a production application, that action would be protected or removed.

## Tradeoffs

The import currently runs synchronously in the web request. That keeps the app easy to run and review for this assignment. For large files, I would move the importer into a background job and show progress in the UI.

Raw CSV rows are stored in the database for auditability. This helps debugging, but it also means sensitive source data is retained. A production version would need stricter retention rules, encryption, access controls, and careful logging.

SQLite is used locally because it makes setup simple. PostgreSQL is a better choice for a shared environment, and the app includes production configuration for it.

The importer is a plain Ruby service object. I chose that because it keeps the controller thin and makes the migration rules easy to test. If the app supported many source systems, I would split source-specific mappings from shared normalization logic.

## Future Improvements

- Run imports in background jobs.
- Store uploaded files with Active Storage.
- Add authentication and role-based access.
- Add stronger PHI protections.
- Add configurable mappings per source EMR.
- Add downloadable migration reports.
- Add province-specific health number validation where rules are known.
- Add reviewed rollback support with before/after snapshots if operators need undo capability.

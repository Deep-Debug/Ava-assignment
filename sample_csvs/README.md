# Sample CSVs For Manual Testing

Upload these files through the app at `http://localhost:3000`.

- `01_valid_patients.csv` - clean rows with mixed province/name/phone formats.
- `02_invalid_contact_and_dob.csv` - invalid emails, phones, dates, and unknown sex.
- `03_missing_unknown_identity.csv` - rows that should be skipped because identity is missing or invalid.
- `04_duplicate_keys_and_updates.csv` - duplicate natural keys in one file; latest row wins.
- `05_partial_addresses_and_names.csv` - partial addresses and unknown-like name values.

Tip: upload the same file twice to test idempotency. The first clean run should create valid patients; the second run should mark them unchanged unless duplicate rows within that file intentionally update the same key.

# Backup and restore

## Goal

Let users keep an offline copy of their budget data and recover it on this device or in a fresh installation.

## Flow

- Open Backup and restore from Settings on Android, iOS, or macOS. Export saves a versioned JSON file to a user-selected location. The screen identifies it as an unencrypted financial record.
- Choose a backup to validate and preview its date and counts for budget records, transactions, recurring bills, and installments. Canceling leaves the database untouched.
- Confirm Replace local data to restore. Save a recovery copy of the current data in private app storage before writing any replacement rows. Keep the latest recovery copy available from the same screen for export or restore. If the recovery copy cannot be saved, stop before changing the database.
- Restore in one SQLite transaction. Unsupported versions, malformed data, and database errors leave existing data intact. After a successful restore, refresh the active profile, budget history, and local notification schedules.

## Data and compatibility

Include the local profile, monthly budget history, transactions, currency and preferences, recurring schedules, installment amounts, and payment history. Exclude user passwords and device notification preferences and delivery history. Preserve existing device credentials separately. Restore replaces portable records on the device. No account, network, or schema migration is required. Files over 32 MiB are rejected. The first format version is independent of SQLite schema versions.

## Acceptance checks

- Export a populated installation and restore it into a fresh local database. Verify budget balances, transaction dates, recurring installments and payment links, and currency settings.
- Confirm credentials do not appear in the backup. Verify preview and explicit confirmation precede replacement.
- Verify malformed, unsupported, and inconsistent files cannot replace existing data. Verify failure to write the recovery copy blocks replacement.
- Restore the recovery copy and confirm the previous dataset is available again.

Format version 7 includes [Regular and Occasional account types](account-types.md). Backups from versions 1 through 6 restore accounts as Regular. Version 6 includes [inactive account status](inactive-accounts.md). Backups from versions 1 through 5 restore accounts as active. The backup stores each cycle’s budget and balance, including amounts carried into Occasional accounts.

Format version 5 includes [recurring bill autopay](recurring-bill-autopay.md). Format version 4 includes [bill frequency and skipped installments](flexible-recurring-bills.md). Format version 3 includes [transaction categories and tags](transaction-categories-and-tags.md). Version 2 includes [custom cycle history](custom-budget-cycles.md). Version 1 backups restore the default calendar-month schedule. Versions 1 and 2 restore transactions without labels. Versions 1 through 4 restore bills with autopay off.

## Verification

All 27 Flutter tests passed. The macOS integration test verified a round trip into a fresh database with an initialized local profile, password exclusion and device credential preservation, recurrence links, invalid and unsupported input, recovery write failure, and restoring the recovery copy. Native picker interactions and mobile builds were not verified.

The account types integration check restored an inactive Occasional account from version 7 and verified the defaults for backup versions 1 through 6.

# Home account order

Order the budget accounts on each Home cycle by the latest transaction attached to each account in that cycle. Compare the recorded transaction date first and use the later-inserted transaction when dates match. Put accounts without transactions below those with activity and keep their existing newest-account-first order.

Use the transaction's updated timestamp when an older record has no transaction date. Sorting queries existing local records, works offline, and requires no migration.

Verify by adding transactions to different accounts, including a backdated transaction and two transactions with the same date. Check the order after returning to Home and confirm that accounts without transactions stay below accounts with activity.

Verification: All 34 Flutter tests passed. The query passed SQLite checks for backdated transactions, equal dates, legacy records, accounts without activity, previous cycles, and deletion of the latest transaction. The Home screen was not checked on a physical device.

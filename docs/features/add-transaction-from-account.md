# Add transactions from account activity

Add an **Add transaction** button to the budget account's transaction list, including when the list is empty, and to the read-only transaction details screen. Both buttons open the standard transaction form with a fresh draft and the current-cycle account selected when available. The details screen still offers Duplicate for copying an existing entry.

Returning to the account's transaction list reloads its entries and totals while keeping its date filter. Returning to transaction details refreshes the original entry and the registered Home and Transactions controllers. If the account is unavailable in the current cycle, the standard form allows choosing another account or creating one when the list is empty.

The existing local save flow handles validation and storage. No data migration or network connection is required. Verify both entry points, including an empty account, a historical account, and cancellation. Confirm a new entry appears under the account when it matches the selected date filter.

Verification: All 34 Flutter tests passed. The two new entry points were reviewed in code and were not exercised on a physical device.

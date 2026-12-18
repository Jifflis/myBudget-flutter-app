# Add transactions from account activity

**Add transaction** is available on the transaction list of an active budget account, including an empty list, and on the read-only transaction details screen. Both entry points open a fresh draft and select the current-cycle account when it is active and available. Transaction details also offers **Duplicate** for copying an existing entry.

Returning to the account's transaction list reloads its entries and totals while keeping its date filter. Returning to transaction details refreshes the original entry, Home, and Transactions. The form lists active Regular and Occasional accounts in the current cycle. If the original account is unavailable, choose another active account. If the list is empty, create an account or reactivate one from Home.

The existing local save flow handles validation and storage. No data migration or network connection is required. Verify both entry points, including an empty account, a historical account, and cancellation. Confirm a new entry appears under the account when it matches the selected date filter.

Verification: All 34 Flutter tests passed. The two new entry points were reviewed in code and were not exercised on a physical device.

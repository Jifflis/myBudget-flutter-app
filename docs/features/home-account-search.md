# Search budget accounts on Home

The Home app bar has a **Search accounts** action. It opens a focused search field in the app bar and filters the visible cycle's budget accounts as the user types. Match any part of the account name, ignoring case and surrounding whitespace. Keep matching accounts in their existing transaction order and keep the cycle totals visible.

Closing search restores the full list and app bar actions. Changing cycles closes the search. If an existing account list has no matches, show a message. An empty cycle keeps its normal empty state. Searching uses local accounts and requires no migration or network access.

Verify with partial names and mixed case. Check a query with no matches, a cycle with no accounts, and closing search. Tap a filtered account and confirm the transaction form uses that account.

Verification: All 35 Flutter tests passed. A widget test covers opening search from the app bar, case-insensitive partial matches, no results, and restoring the list. Search was not checked on a physical device.

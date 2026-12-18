# Search budget accounts on Home

The Home app bar has a **Search accounts** action. It opens a focused search field and filters account names within the selected tab and cycle. Matching ignores case and surrounding whitespace. Matching accounts retain their order, and the Regular and Occasional totals cover all active accounts in the selected tab.

Closing search restores the full tab list and app bar actions. Changing tabs keeps the query, and changing cycles closes search. A tab with accounts shows a no-match message when a query finds none. An empty tab keeps its normal empty state. Searching uses local accounts and works offline.

Verify with partial names and mixed case. Check a query with no matches, a cycle with no accounts, and closing search. Tap a filtered account and confirm the transaction form uses that account.

Verification: All 35 Flutter tests passed. A widget test covers opening search from the app bar, case-insensitive partial matches, no results, and restoring the list. Search was not checked on a physical device.

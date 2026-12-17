# Transaction search

Open **Search transactions** from the Transactions app bar. A focused search field replaces the title, as on Home. Close search to restore the title, actions, and all entries in the selected day or budget cycle.

Search the selected period by remarks, account name, or amount. Ignore case and surrounding spaces. Accept amounts as entered or displayed with grouping and two decimal places. Keep the query applied after changing dates, switching between Day and Budget cycle, and returning after a transaction is added, edited, or deleted. Display income and expense totals for matching results while a query is active. Distinguish an empty period from a search with no matches.

A failed load shows Retry. When the user switches periods quickly, only the latest request can supply results. Existing transactions continue to use the recorded date, or the updated timestamp if a legacy record has no date. Search uses local data and requires no migration or network access.

Verify that the search field appears in the app bar, matches partial names and formatted amounts, persists across refreshes, and clears when closed. Check no results, load failure, and responses arriving out of order.

Verification: All 37 Flutter tests passed. New tests cover the app bar field, search terms, matching totals, query retention on period changes and retry, and responses that finish out of order. The flow was not tested on a physical device.

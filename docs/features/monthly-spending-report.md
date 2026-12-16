# Monthly spending report

## Goal

Show how much the user received and spent in a calendar month, which budget accounts drove that spending, and how it compares with the previous month.

## Scope and user flow

- Open Reports from the Transactions toolbar. Start in the current month. Use previous and next controls or the calendar to select a month. Future months are unavailable.
- Show income, expenses, and the previous month's expenses alongside the difference. List spending by budget account in descending order and show each account's share of expenses. Display currency amounts alongside the bars.
- Tap an account to open its expense entries for the selected month. Open an entry in the existing transaction details screen. Returning from details reloads the report after an edit, deletion, or payment reversal.
- A month with no records shows zero totals and an empty message. A month with only income shows that total and an empty spending breakdown. A failed load shows a retry action.

## Data and offline behavior

Read local transactions by recorded date, using the same income and expense classification as Transactions. Bill payments appear in their payment month. Group expenses by budget series so entries tied to prior monthly copies of the same account are counted together. Keep expenses with missing accounts visible under their own account ID with a fallback label. No migration, network, or account registration is required. Export and custom budget cycles are outside this scope.

## Acceptance checks

- Compare income and expense totals with the Transactions month view for the same date. Add a backdated expense and verify that the report counts it in the recorded month.
- Select January and check its comparison with December. Verify zero and income-only months and selecting a prior year.
- Open an account's expenses and edit or delete a transaction. Verify that the report recalculates totals and account spending when returning.

The report follows [custom budget cycle](custom-budget-cycles.md) dates when configured and labels transition periods.

## Verification

All 27 Flutter unit and widget tests passed. A native macOS integration test opened Reports from Transactions, checked income and spending across two adjacent months, opened a budget expense, deleted it through transaction details, and verified the updated comparison. Mobile layouts and the calendar picker were not manually verified.

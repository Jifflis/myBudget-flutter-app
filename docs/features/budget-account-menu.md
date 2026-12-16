# Budget account menu

On Home, each account in the current cycle has an overflow menu with **Update** and **View transactions**. Update opens the existing budget editor. Cancel returns to Home without saving. View transactions lists income and expenses for that account in the current budget cycle, using recorded dates and the budget series to recognize references to earlier copies. Show the covered dates and total income and expenses from the listed entries. Empty cycles show zero totals, and a failed load offers a retry action. Selecting a transaction opens its existing details and reloads the list on return.

The account list opens on the current cycle. **Date range** accepts an inclusive start and end date through today, including ranges that cross cycles. Applying a range updates the list and both totals together. Canceling the picker keeps the current filter, and **Current cycle** restores the default. **Last cycle** selects the immediately preceding budget period, including a transition period. **Last 30 days** includes today and the previous 29 calendar days. Returning from transaction details retains the selected filter.

Past cycles stay read-only on Home. Tapping the body of a current account still opens Add Transaction. This feature uses the local database and needs no migration, account, or network.

## Acceptance checks

- Open Update from the menu and verify the form starts in edit mode.
- Open View transactions and verify both income and expenses appear for the selected account and date range, including transactions at the start of the cycle. Verify other accounts and dates are excluded.
- Open a transaction and return to the list. Verify an account with no entries shows an empty state.

## Verification

All 33 Flutter tests passed. The macOS Home integration test opened the menu, verified current-cycle filtering, income and expense totals, and transaction details navigation, and opened the budget editor in edit mode. The test also verified that Cancel returns to the Home budget list.

The macOS integration test also verified a date range spanning multiple cycles, inclusive endpoints, matching totals, and resetting to the current cycle.

The iPhone simulator passed the 360-pixel-wide workflow for the quick ranges, picker, and totals after edits and deletions while keeping the chosen range. The Android debug APK built, but the emulator test could not obtain a debug connection and a restart was blocked by disk space.

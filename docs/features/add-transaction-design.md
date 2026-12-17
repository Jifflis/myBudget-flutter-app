# Add Transaction design

## Goal and flow

Make the amount, transaction type, and Save action easy to find. Start with a shared Expense and Income control and a prominent amount field that shows the configured currency. Group the budget and date together. On narrow screens, stack the fields. On wider screens, place the budget and date side by side. Keep Save visible below the scrollable form when there is room. On short layouts, keep it in the scrollable content so it remains reachable with the keyboard open.

Show loading, retry, and no-budget states. Preserve preselected accounts, duplicated drafts, and amount validation. A successful save returns to the previous screen. The date picker includes the current custom cycle when it begins before the current calendar month.

## Data and compatibility

The redesign uses the existing transaction and budget repositories. It works offline and requires no migration or new permissions.

## Acceptance checks

- Open Add Transaction at phone and desktop widths. Verify the amount, type, budget, date, optional remarks, and Save remain reachable.
- Switch income and expense, select a date, and save. Verify validation, the return to the previous screen, and stored transaction behavior.
- Verify the remembered budget, duplicate draft, and missing-budget shortcut.

The [View Transaction design](view-transaction-design.md) uses the same amount and type controls in edit mode.

## Verification

All 33 Flutter tests passed. The macOS and iPhone simulator entry workflows passed at 360- and 1050-pixel widths, including the segmented control, date picker, and saving a duplicate with its chosen budget. The macOS budget workflow also verified the empty form and stored transaction behavior.

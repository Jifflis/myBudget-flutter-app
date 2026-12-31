# Add Transaction design

## Goal and flow

Make the amount, transaction type, and Save action easy to find. Start with a shared Expense and Income control and a prominent amount field that shows the configured currency. Group the budget and date together. On narrow screens, stack the fields. On wider screens, place the budget and date side by side. Keep Save visible below the scrollable form when there is room. On short layouts, keep it in the scrollable content so it remains reachable with the keyboard open.

Show loading, retry, and no-budget states. Preserve preselected accounts, duplicated drafts, and amount validation. A successful save returns to the previous screen. The date picker includes the current custom cycle when it begins before the current calendar month.

The Expense and Income selector highlights the selected option with a contrasting fill. Leave 32 logical pixels between the selector and the amount field. The amount field uses large, bold digits, a neutral background, and a smaller, softer **Enter amount** placeholder when empty. A stronger outline marks keyboard focus.

Start new transactions with **Category and tags** collapsed. Users can expand it to add optional labels and collapse it again without clearing them. Duplicate Transaction starts with the section open so users can review the copied labels.

## Data and compatibility

The redesign uses the existing transaction and budget repositories. It works offline and requires no migration or new permissions.

## Acceptance checks

- Open Add Transaction at phone and desktop widths. Verify the amount, type, budget, date, optional remarks, and Save remain reachable.
- Switch between Expense and Income and focus Amount. Check that the empty field shows **Enter amount**, the focus outline is visible, and the currency and entered value remain readable.
- Switch income and expense, select a date, and save. Verify validation, the return to the previous screen, and stored transaction behavior.
- Verify the remembered budget, duplicate draft, and missing-budget shortcut.
- Open a new transaction and check that category and tag inputs are hidden. Expand the section and check for space below Tags before the divider. Enter labels, collapse it, and save. Verify that the labels were saved.

The [View Transaction design](view-transaction-design.md) uses the same amount and type controls in edit mode.

## Verification

All 33 Flutter tests passed. The macOS and iPhone simulator entry workflows passed at 360- and 1050-pixel widths, including the segmented control, date picker, and saving a duplicate with its chosen budget. The macOS budget workflow also verified the empty form and stored transaction behavior.

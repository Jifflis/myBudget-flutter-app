# Faster transaction entry

## Goal

Make repeat transactions faster by remembering the last budget a user saved a transaction against and allowing an existing transaction to be copied into a new draft.

## Scope

- Remember budget selection for manual entries.
- Duplicate an income or expense from its detail screen.
- Offer a shortcut to create a budget when the current month has none.
- Automatic payments and recurring bill schedules follow their own flow.

## User flows

1. Open **Add Transaction** from **Transactions**. The form selects the last-used budget if it is available in the current month. Otherwise, it selects the first available current-month budget.
2. Open **Add Transaction** from a specific budget. That budget takes priority over the remembered selection.
3. Open **Duplicate** on a transaction. The new draft uses today's date and copies the amount, type, and remarks. It selects the current month's copy of the original budget when available. If that budget is unavailable, the user must select a budget before saving. The reserved system-generated remark is cleared when copying an automatic entry.
4. When the current month has no budgets, use **Add budget account** to create one. The transaction form reloads its available budgets on return.
5. Changing a draft has no effect on the original. Saving creates a separate transaction, and canceling leaves both the original and the remembered budget intact.

## Data and compatibility

SQLite database version 5 adds a nullable field for the last-used budget's series ID. The series ID lets the app find the corresponding budget after a monthly rollover. Existing installations start with no remembered budget. The expense or income entry, updated budget totals, and remembered selection are saved together. The feature works offline.

## Acceptance checks

| Scenario | Expected result |
| --- | --- |
| Duplicate last month's grocery expense and change the amount | The new expense uses today's date and this month's groceries budget. The original keeps its amount, date, and budget. |
| Save and reopen Add Transaction | The last successfully used budget is selected, including after reloading settings from SQLite. |
| Start from a specific budget | The explicitly selected budget takes priority over the remembered one. |
| Duplicate with an unavailable original budget | The draft keeps the available transaction details and requires the user to pick a current budget. |
| Open with no current budgets | The form offers an Add budget account shortcut. |

The [Add Transaction design](add-transaction-design.md) specifies the form layout and its responsive behavior.

## Verification

The Flutter suite passed with 20 tests. The macOS [faster entry integration test](../../integration_test/faster_transaction_entry_test.dart) verified duplication, persisted budget selection, and explicit budget selection. The existing macOS budget workflow and iPhone simulator recurring-bills integration tests also passed with the updated schema.

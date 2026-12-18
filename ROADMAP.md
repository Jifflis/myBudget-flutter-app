# My Budget feature roadmap

Implement features one at a time using the release plan below. Each feature is complete when its acceptance checks pass and existing budgets and transactions continue to work.

## Release plan

| Release | Scope |
| --- | --- |
| **1.x** | Keep improving the offline app. Ship [categories and tags](#9-transaction-categories-and-tags), [flexible recurring bills](#11-flexible-recurring-bills), and [CSV export](#13-csv-transaction-export) as each is ready. |
| **2.0** | Make [optional accounts and online sync](#8-optional-accounts-and-online-sync) the headline feature. Build the backend in a separate repository and verify account recovery, account isolation, and conflict handling before enabling production sync. Budgeting remains available offline without registration. |

[Balance forecasts](#10-balance-forecast) and [savings goals](#12-savings-goals-and-sinking-funds) can ship independently when ready. Neither is a requirement for 2.0.

**2.0 release check** — Edit a budget offline on one device and reconnect. Verify the change appears exactly once on the second device and existing data on both devices is preserved.

## 1. Recurring bills

**Initial implementation** — Open recurring bills from the Bills tab or the due-soon shortcut on Home. Home keeps the full list of budget accounts, and Bills has separate Upcoming, Overdue, Paid, and Paused tabs. Paid bills return to Upcoming in their next due month. Monthly bills are paid manually against budgets with auto-deduction turned off. Each successful payment records one expense and advances the next due date. New budgets use Recurring Bills for scheduled expenses. Existing auto-deduction budgets can turn off future automatic entries while retaining their recorded expenses.

- Add a Recurring bills screen where users can link a bill to a budget account, set an amount and schedule, and pause or edit the bill.
- Show upcoming bills on Home. Start with monthly bills and a manual **Mark as paid** action so users can confirm the actual amount and date before recording the expense.
- Preserve existing auto-deduction behavior and prevent auto-deduction and a recurring bill from recording the same expense twice.

**Acceptance check** — Set up a monthly rent bill, see when it is due, record a payment, and confirm that the next due date appears. Repeated taps and app restarts leave one transaction for that bill occurrence.

**Current navigation** — Open recurring bills from the **Bills** tab. Home groups budget accounts into [Regular, Occasional, and Inactive tabs](docs/features/account-types.md).

### Follow-up — Independent installments and more schedules

[Feature specification](docs/features/recurring-bill-installments.md)

The initial release supports monthly bills, shows one unpaid installment per schedule, and blocks payments before the installment’s month. The follow-up will give each installment its own due date and payment status.

- **Unpaid installments.** If June rent is unpaid on July 1, June stays in **Overdue** while July appears in **Upcoming**. Paying either installment changes only that installment’s status.
- **Advance payments.** Let the user select a specific future installment and enter the actual payment date. If the user pays July rent in June, the July installment moves to **Paid** and stays out of Upcoming. The expense appears in June Transactions and counts against June’s budget.
- **Shorter months.** Preserve the existing month-end rule. If a schedule’s preferred due day is missing, use that month’s last day and retain the preferred day for later months. A schedule anchored on March 31 is due April 30 and then May 31.
- **Other schedules.** Weekly bills repeat every seven days on the original weekday. Quarterly bills repeat every three calendar months from the original due date. Yearly bills repeat in the original month on the original day. Apply the shorter-month rule to quarterly and yearly schedules, including yearly bills due on February 29.

**Phase 1 implemented** — Independent monthly installments, multiple overdue installments, advance payments, scoped amount edits, schedule deactivation, payment reversal, and migration. Generate tracked missing installments through the current month and generate future installments on demand. Enforce one installment per schedule and due date. Preserve existing transactions and known obligations without inferring older missing payments.

[Bill reminders feature specification](docs/features/bill-reminders.md) covers local notices enabled by default 7 days and 3 days before a bill is due, on the due date, and daily when overdue.

**Phase 2 implemented** — Weekly, quarterly, and yearly schedules, plus skipping and restoring individual installments. See [Flexible recurring bills](#11-flexible-recurring-bills) for scope and acceptance checks.

**Phase 3** — Add partial payments and automatic payment recording.

**Acceptance checks**

- Leave June rent unpaid and open the app on July 1. Confirm both installments are visible in their respective tabs. Pay July and verify June remains overdue.
- Pay a July installment in June. Confirm July stays out of Upcoming and exactly one expense appears in June Transactions and June’s budget.
- Verify that March 31 advances to April 30 and then May 31. Verify both leap-year and non-leap-year February dates.
- Check a weekly schedule across a month boundary, a quarterly schedule anchored on January 31, and a yearly schedule anchored on February 29. Confirm the original weekday or preferred calendar day is retained after shorter periods.

## 2. Faster transaction entry

[Feature specification](docs/features/faster-transaction-entry.md)

**Initial implementation** — Transaction details offer Duplicate, and Add Transaction remembers the last saved budget across launches. Drafts use the current month's budget accounts, with a shortcut to create one when the list is empty.

- Remember the last-used budget account when entry starts from Transactions. Entry from a specific budget opens with that budget selected.
- Add **Duplicate** to transaction details. Open an editable draft with the original account, type, amount, and remarks, using today's date.
- Guide users to create a budget account when none are available.

**Acceptance check** — Duplicate a grocery expense, change the amount, and save it. Verify that the original transaction is intact.

## 3. Budget alerts

[Feature specification](docs/features/budget-alerts.md)

- Add an optional warning threshold per budget, defaulting to 80% spent when enabled.
- Show **Approaching limit** and **Over budget** on Home and in budget details. Offer local notifications when spending reaches either alert level, enabled by default with a Settings switch.
- Recalculate the status when transactions are added, edited, or deleted. Start each new period with its own alert status.

**Acceptance check** — Record an expense that crosses the threshold. Verify that the warning appears and clears after editing or deleting the expense when spending falls below the threshold.

## 4. Monthly spending report

[Feature specification](docs/features/monthly-spending-report.md)

- Add a Reports screen with a month selector, total income and expenses, and spending by budget account.
- Compare spending with the previous month and show amounts alongside any chart.
- Let users open a budget account's transactions from the report.

**Acceptance check** — Reconcile report totals with Transactions for the same month. Edit or delete an entry and verify that the report reflects the change.

## 5. Backup and restore

[Feature specification](docs/features/backup-restore.md)

- Export a versioned backup containing budgets, transactions, settings, and recurring bills.
- Validate backups and preview their contents before restoring. The first release replaces local data after confirmation and creates a recovery copy before replacement.
- Exclude app-lock credentials. Explain that backup files contain financial records.

**Acceptance check** — Restore a backup into a fresh installation and verify that records and totals match. Try an invalid or unsupported file and verify that existing data stays intact.

## 6. App lock

[Feature specification](docs/features/app-lock.md)

- Complete passcode creation, confirmation, change, and removal. Lock the app at launch and after the configured time away.
- Add optional biometric unlock on supported devices, with the passcode as a fallback.
- Define the forgotten-passcode recovery flow before enabling the feature. Test failed attempts and interrupted setup.

**Acceptance check** — Verify the lock at launch and on resume, then confirm that the passcode works when biometrics are unavailable.

## 7. Custom budget cycle

[Feature specification](docs/features/custom-budget-cycles.md)

- Let users choose a monthly start day, preview the next period, and define how the app handles a start day that falls after the end of a shorter month.
- Apply changes to future periods and preserve the original dates of completed periods.
- Use the same boundaries for rollover, reports, and alerts. Keep recurring bill due dates independent of the budget cycle.

**Acceptance check** — Set a cycle from the 15th to the 14th. Verify that transactions and totals appear in the correct period and that crossing into the next period creates one rollover.

## 8. Optional accounts and online sync

**Goal** — Keep My Budget usable without an account. Users who register and explicitly enable sync can upload their budget data to our server and use it across devices.

### Flutter app

- Keep offline mode as the default for new and existing users. Offer **Continue offline** during onboarding and **Enable sync** in Settings so users can opt in later. Declining keeps all budgeting features available and sends no budget data to the server.
- Explain which records will sync before asking for consent. Require both a signed-in account and explicit sync consent before uploading any budget data. The first sync includes existing local budgets, transactions, recurring bills, and preferences that apply across devices. Device-only settings and app-lock credentials stay local.
- Write changes to local storage first in either mode. For users with sync enabled, queue changes made without a connection and send them when connectivity and a valid session return. Show the last successful sync and indicate pending changes or errors.
- On first sync, reconcile local records with any data already in the account. Preserve stable record IDs and flag conflicting edits for review instead of silently overwriting them.
- Provide **Turn off sync** in Settings. Stop new uploads and keep the local data usable. Explain that disabling sync leaves previously uploaded data on the server, and provide a separate way to request its deletion.

### Separate backend project

- Build and deploy the backend from its own repository. Define the versioned app-to-server API before implementing client sync. Keep the backend technology and hosting choices open until implementation planning.
- Provide account registration, sign-in, recovery, and session management. Authorize every sync operation against the signed-in account and enforce per-account access to records.
- Support first upload and incremental sync, with stable record IDs, revision checks for concurrent edits, deletion tracking, and retry-safe writes.
- Define the uploaded data, retention, export, and deletion behavior. Configure encrypted transport and storage, and keep budget record contents out of operational logs.
- Add backend tests for account isolation, retries, conflicts, and deletions. Exercise the full Flutter-to-backend flow in a test environment before enabling uploads in production.

### Implementation order

1. Define consent, data scope, sign-out and account-deletion behavior, and the sync API contract.
2. Create the backend project and implement account and sync APIs in a test environment.
3. Add Flutter registration, sign-in, sync settings, and first upload.
4. Add offline queuing, cross-device reconciliation, sync status, and the opt-out flow.

**Acceptance checks**

- Decline registration or sync, then use the app offline. Existing records and budgeting features remain available, and no budget data is sent to the server.
- Register and enable sync. Confirm existing local records upload once and appear after signing in on a second device.
- Create, edit, and delete records without connectivity. Reconnect and verify that pending changes sync without duplicates. Verify that conflicting edits from two devices are surfaced for review.
- Turn off sync and verify that subsequent changes stay local. Verify account isolation and confirm that requesting cloud data deletion follows the stated behavior.

## 9. Transaction categories and tags

[Feature specification](docs/features/transaction-categories-and-tags.md)

- Let users assign an optional category and multiple tags when adding or editing a transaction. Existing entries can stay uncategorized.
- Filter Transactions and Reports by category or tag across budget accounts. Show categorized spending and an Uncategorized total within the selected date range or budget cycle.

**Acceptance check** — Categorize dining expenses in two different budget accounts. Verify that the selected cycle’s category total includes both entries, and that editing a category updates the report.

## 10. Balance forecast

- Show the recorded balance alongside a projected balance after upcoming bills and user-entered expected income.
- Let users see which expected inflows and outflows contribute to the forecast. Clearly label projected amounts and exclude paid or skipped installments from future deductions.

**Acceptance check** — Add an expected payday and an unpaid bill. Verify the projected balance, then record the bill payment and confirm it is counted only once.

## 11. Flexible recurring bills

[Feature specification](docs/features/flexible-recurring-bills.md)

- Extend [recurring bill installments](#follow-up--independent-installments-and-more-schedules) with weekly, quarterly, and yearly schedules. Keep the chosen weekday or preferred calendar day across shorter months.
- Let users skip an individual unpaid installment while preserving its history and the rest of the schedule.

**Acceptance check** — Skip one weekly installment and verify the next one still appears. Check that a quarterly bill anchored on the 31st clamps in a shorter month and returns to the 31st when available.

## 12. Savings goals and sinking funds

- Let users set a target amount and optional target date for a savings goal or planned expense.
- Track contributions and withdrawals across budget cycles so progress carries forward. Keep goal transfers distinct from recorded income and expenses.

**Acceptance check** — Contribute toward an annual bill in two budget cycles, then withdraw part of the balance. Verify that progress carries forward and the transfers do not inflate income or expenses.

## 13. CSV transaction export

[Feature specification](docs/features/csv-transaction-export.md)

- Export transactions from a selected date range, with an optional budget account filter.
- Include the recorded date, account, type, amount, currency, and remarks. Include categories and tags when available.

**Acceptance check** — Open a filtered export in a spreadsheet. Verify the row count and totals against the app for the same dates, including an entry with commas or line breaks in its remarks.

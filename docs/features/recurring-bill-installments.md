# Recurring bill installments

**Status** — Phase 1 implemented. Phases 2 and 3 remain planned.

## Goal

Let users track each occurrence of a recurring bill independently. June rent can remain overdue while July rent is upcoming, and a payment can settle either installment using the date the money actually left the budget.

Keep three records separate:

- A **recurring schedule** defines when money is owed and the default amount.
- An **installment** represents one obligation, with its own due date, amount, and payment status.
- A **transaction** records the actual payment amount and date and updates the budget for that date.

### Choose a budget account

In **Add recurring bill** or **Edit recurring bill**, type any part of an eligible account’s name into **Budget account**. Suggestions match without regard to case. Select a suggestion to link the account. A new bill starts with the first eligible budget selected. Editing keeps the linked account selected when it is eligible. If you change the text, choose a suggestion before saving. Only active accounts with legacy auto-deduction turned off are eligible.

The macOS bill workflow verified case-insensitive partial matching, validation when no eligible account matches, and saving the selected account.

Bill cards show an **Account inactive** badge beside the linked account when that account is inactive, so users can identify why it cannot be used for new payments. The schedule and existing installments remain visible; reactivation or editing the schedule to use an active account restores payment eligibility.

## Implementation phases

| Phase | Scope |
| --- | --- |
| 1 | Independent monthly installments, multiple overdue installments, advance payments, amount changes for one or future installments, schedule deactivation, payment reversal, and migration of existing data. |
| 2 | Weekly, quarterly, and yearly schedules, plus the ability to skip an installment. |
| 3 | Partial payments and automatic payment recording. |

Phase 1 continues to use manual payment confirmation and supports one active payment per installment. It works offline using local SQLite.

## Phase 1 behavior

### Due dates, generation, and visibility

- Preserve the original preferred day of the month. If a month is shorter, use its last day for that installment and return to the preferred day in the next month that supports it. For a schedule anchored on March 31, the next dates are April 30 and May 31.
- Generate missing installments through the **current billing period** when the app opens, resumes, or needs to refresh the Bills list. In Phase 1 the billing period is the calendar month. If the user returns after several months, generate each missed installment within the schedule’s tracked active history, starting from the migration baseline for existing schedules.
- Generate a future installment on demand when the user chooses that due date for an advance payment. Avoid creating an indefinite list of future installments. Reuse the existing installment for that schedule and date if it was already generated.
- An unpaid installment due before today appears in **Overdue**. An unpaid installment due today or later appears in **Upcoming**. Settled installments appear in **Paid**. An installment’s status is independent of other installments for the same schedule.
- If a May bill is unpaid in July, May and June can both appear in Overdue while July appears in Upcoming.

### Editing installments

- Select **Edit schedule** in Schedules for an active or paused bill. The editor shows the existing name, linked budget, and Autopay. Frequency and first due date inputs appear only in Add recurring bill.

- **This installment only** changes the amount on the selected unpaid installment. Future installments keep the schedule’s existing default.
- **This and future installments** changes the selected unpaid installment and all later unpaid installments on that schedule, including any already generated. The new amount becomes effective from the selected due date. If generation later fills a gap before that date, those earlier installments use the amount effective at the time.
- Previously paid installments, linked payments, and earlier installments keep their amounts. A schedule amount change does not rewrite payment history. The first due date anchors the schedule and is fixed after creation. The schedule name and linked budget can still be edited.

### Deleting a schedule entered by mistake

Use **Delete schedule** in Schedules or Paused, then confirm. This permanently removes the schedule, its unpaid and skipped installments, and its amount changes. A schedule with payment history, including reversed payments, cannot be deleted. The app explains the restriction and offers pausing as the way to stop future generation. Deletion runs offline in one database transaction and needs no migration. The next reminder refresh removes the deleted installments from the reminder queue.

### Advance payments and reversals

- Let users choose an existing installment or a valid future due date, then confirm the amount and actual payment date. Pay the selected installment only. A July installment paid in June stays out of Upcoming and the expense is recorded in June Transactions against June’s budget.
- Validate that the linked budget has an eligible account for the actual payment date. If it does not, leave the installment unpaid and explain why the transaction could not be recorded.
- Link a payment transaction to exactly one installment. Record the transaction, the installment’s paid status, and the resulting budget change together. Repeated submission of the same payment leaves one transaction and one budget deduction.
- Deleting a linked payment transaction reverses its budget effect and reopens the installment in the same operation. It appears in Upcoming if due today or later, or Overdue if its due date has passed. Keep the installment and enough reversal information to distinguish a reversed payment from an installment that was never paid. A repeat reversal must leave the budget balance unchanged.

### Pausing and deactivating schedules

- Pausing or deactivating a schedule stops future installment generation. Existing unpaid installments stay visible and payable in their due-date views. Existing paid installments and payment history stay intact. The schedule remains identifiable as paused or inactive in its management view.
- Resuming starts generation with the next scheduled occurrence on or after resumption. Existing obligations remain, and dates in the inactive interval without an existing installment are left ungenerated.

## Storage and migration

- Give each installment a stable ID. Enforce `UNIQUE (recurring_bill_id, due_date)` with a database constraint. Store due dates as calendar dates. Run catch-up and on-demand generation through the same retry-safe operation and reuse records on uniqueness conflicts.
- Preserve existing recurring schedules, transaction IDs, transaction dates, budgets, and payment history. Convert each legacy paid occurrence into a paid installment and attach its existing payment transaction where the relationship can be verified. If a legacy payment record points to a missing transaction, retain the legacy history for review and avoid creating a replacement expense or changing the balance during migration.
- For an existing schedule, preserve the single outstanding installment shown by the legacy app, including an overdue occurrence, if one is identifiable. Start new generation in the month of the upgrade or the month after the known outstanding installment, whichever is later. This preserves the known outstanding installment and avoids inventing obligations in the intervening historical months. Document the cutoff in the migration and verify that re-running the upgrade preserves the same records and totals.
- Migrate schedule activation state. Previously paused schedules must retain known installments and must stay outside catch-up generation until resumed. The migration adds or links installment records and leaves recorded transaction amounts and budget totals intact.

## Phase 2 date rules

- **Weekly** repeats every seven calendar days on the original weekday.
- **Quarterly** repeats every three calendar months from the original anchor date.
- **Yearly** repeats in the original month on the preferred day. February 29 schedules fall on February 28 in non-leap years and return to February 29 in leap years.
- Quarterly and yearly schedules use the same shorter-month rule as monthly schedules. Treat a skipped installment as its own recorded outcome so catch-up does not recreate it.

## Acceptance checks

| Scenario | Expected result |
| --- | --- |
| June rent is unpaid when July begins | June appears in Overdue and July in Upcoming. Paying July leaves June overdue. |
| July rent is paid in June | Only July is marked Paid. One expense appears in June Transactions and June’s budget. |
| Edit one unpaid installment, then edit another with future installments | The single edit affects one obligation. The future edit changes eligible later amounts and their default. Paid and earlier installments are preserved. |
| Open Schedules, select Edit schedule, rename a bill, and save | The action appears only in Schedules. The editor shows only the existing name, linked budget, and Autopay. Bill cards show the new name after saving, and frequency, first due date, installment amounts, and payment status are preserved. |
| Cancel deletion, then confirm deletion of a schedule with no payment history | Cancel preserves the schedule. Confirm removes the schedule, its unpaid and skipped installments, and their reminders. |
| Try deleting a schedule with an active or reversed payment | The app explains the restriction and preserves the schedule and payment history. |
| Reopen the app after missing several months, then run generation again | All tracked missing installments through the current month are present once. An explicitly requested future installment is also present once. |
| Deactivate and resume a schedule | Existing obligations and payments remain. Dates while inactive are left ungenerated, and generation resumes from the next scheduled occurrence. |
| Delete a linked payment | Its budget deduction is reversed once. The installment returns to Upcoming or Overdue based on its due date and can be paid again. |
| Migrate a legacy database with paid, unpaid, paused, and ambiguous historical records | Transactions, schedules, known payments, and identifiable open obligations survive the upgrade. Older gaps stay ungenerated and balances stay unchanged. |
| Test month-end scheduling and later frequency rules | The preferred day or weekday survives shorter periods. Verify March 31, April 30, May 31, and both leap-year and non-leap-year February. |

Verify date calculations with unit tests. Use isolated SQLite integration tests for migration, generation retries, payment and reversal, and edits with already-generated future installments. Verify the Bills and Transactions flows in the native app before release.

Saving through Edit schedule remains a manual acceptance check.

Schedule deletion compiled and hot reloaded on macOS. The confirmation, payment history safeguard, and reminder refresh remain manual acceptance checks.


## Verification

The Flutter unit and widget suite passed with 20 tests. The macOS [installment integration tests](../../integration_test/recurring_installments_test.dart) verified catch-up, advance payments, scoped edits, deactivation and resumption, payment reversal, and preservation of known legacy obligations and balances. Existing payments with an unverifiable transaction link remain marked paid without a replacement transaction.

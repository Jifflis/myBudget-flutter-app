# Recurring bill autopay

Add an **Autopay** switch to recurring bill setup and editing for bills paid by an external provider. When enabled, My Budgeter records the installment amount as an expense dated on the due date. The switch records payments in My Budgeter and does not initiate transfers. Schedules show which bills use autopay.

- Turning autopay on applies to installments due today or later. Previously overdue items stay available for manual payment.
- Reconcile due installments on launch, resume, and when a new day starts while the app is open. Catch up on eligible dates after reopening. Processing works offline.
- Start launch catch-up after the first screen can render. Generate and record installments in small database transactions so other operations can run between batches. Keep existing balances visible until the updated totals are ready.
- Skip paused, skipped, already paid, and reversed installments. Resuming a paused autopay schedule starts automatic recording from the resume date. A missing or incompatible budget leaves the installment open for review and does not block other bills.
- Use the existing payment and installment records to prevent duplicates, including after retries and early manual payments. Record the expense against the budget cycle containing its due date.
- Existing bills default to autopay off. Store the effective date with the schedule and carry it through backup and restore.

## Acceptance checks

- Enable autopay for a due-today bill and confirm it moves to Paid and updates the account and cycle totals once.
- Verify later due dates are never recorded early. Reopen after a due date and verify the recorded expense uses that due date. Check that old overdue, paused, skipped, reversed, and already paid items are excluded.
- Verify the switch persists, enabling autopay does not transfer money, and older backups restore with autopay off.

## Verification

All 49 Flutter unit and widget tests and six macOS integration tests passed. The integration tests covered the due-date cutoff, catch-up across cycles, duplicate prevention, paused and skipped schedules, manually paid and reversed installments, cycle totals, and backup compatibility. Foreground midnight timing has yet to be tested on a device.

After batching, six targeted unit and widget tests and all six macOS recurring-installment integration tests passed. The 1,000-installment test verified that another database read could complete during catch-up and that a second run recorded zero duplicates. It took approximately 1.15 seconds on the development Mac. Android timing was not measured.

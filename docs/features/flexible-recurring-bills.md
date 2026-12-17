# Flexible recurring bills

Create weekly, monthly, quarterly, or yearly bills. The first due date anchors the chosen cadence. Weekly bills keep their weekday. Calendar schedules use the original day, clamping to the last day of short months and returning to the original day when possible. Existing monthly schedules and their history keep their cadence. To use a different cadence for an existing bill, pause the old schedule and create a new one.

Use **Skip installment** on an individual unpaid bill. Skipped installments remain visible under **Skipped** and do not count as due, overdue, or paid. Skipping does not record an expense or change later due dates. **Restore installment** makes that installment payable again. Already paid installments keep existing reversal behavior.

Advance payment selects an actual scheduled date. Pausing preserves existing obligations and resumes from the next scheduled occurrence without filling inactive dates. Reminders cover open installments only.

SQLite version 11 adds frequency and skipped status with monthly and unskipped defaults. Backup format 4 preserves both fields. Formats 1 through 3 restore with the old defaults. All scheduling and payments work offline.

Verify weekly cadence across month boundaries, quarterly schedules anchored on the 31st, and yearly schedules anchored on February 29. Skip and restore one installment and confirm the rest of the schedule, reminders, and account balances behave correctly. Validate legacy migration and backup round trips.

Verification: All 42 Flutter tests passed. Six macOS integration tests passed across the recurring bill UI, installment generation and reminders, legacy migration, and backup restore suites. The new controls were not checked on a physical phone.

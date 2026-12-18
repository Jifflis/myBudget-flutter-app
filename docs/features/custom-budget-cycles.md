# Custom budget cycles

## Goal and flow

Let users align their budget month with payday. Settings → Budget cycle offers start days 1–31, with the 1st as the default. Preview the current, transition (when needed), and first regular dates before saving. A pending choice can be changed or canceled before it takes effect. Home offers Previous cycle and Next cycle controls when history exists, plus a shortcut from historical cycles back to the current cycle.

A change takes effect at the exclusive end of the active period. If the selected day falls later, add a transition period up to that first regular start. For example, switching from the 1st to the 15th in June gives June 1–30, then July 1–14, then July 15–August 14. Clamp starts to the last day of short months, then return to the selected day when possible. Changing the day during a transition schedules another change after the transition ends.

## Data and compatibility

Store changes by effective date locally. Historical periods retain their saved date ranges. Opening or resuming the app catches up missing budget periods. Regular accounts restart with their configured budget and keep any legacy automatic deduction. Occasional accounts carry their closing balance into the new cycle. Both types retain spending alert thresholds. Transition periods use these same rollover rules and have an explicit label.

Budget alerts reset for each period. Reports and the Transactions period filter use recorded dates and show period boundaries. New dated entries and payment transactions use the budget copy for their recorded date when custom cycles are in use. If that budget did not exist in the selected period, show an error before writing the entry. Recurring schedules, installment due dates, and reminder dates remain calendar-based. Backup and restore include cycle rules and accept earlier backups that have none. No account or network is required.

## Acceptance checks

- Schedule the 15th from a calendar-month cycle, verify the transition, and check that the prior period is unchanged.
- Verify leap February and a return to the 31st, and that repeated catch-up creates no duplicate budget copies or automatic transactions.
- Verify that a report, transaction filter, budget account, and spending alert agree at a custom period boundary. Restore a legacy backup and a backup with custom cycles.

## Verification

All 33 Flutter tests passed, including transition periods, leap February, and report date boundaries. Three macOS integration workflows passed for catch-up rollover and dated entries, reports, and restoring both backup format versions. The macOS rollover test also exercised Home’s previous, next, and current cycle controls. Mobile builds and the Settings preview were not manually verified.

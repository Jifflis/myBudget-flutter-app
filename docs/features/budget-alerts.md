# Budget alerts

## Goal

Help users see which budget accounts are approaching their spending limit before they record more expenses.

## Behavior

- Offer a **Spending alerts** switch in Add Budget Account and in Edit Budget for the current period. New budgets start with an 80% warning threshold. Users can turn alerts off or set the threshold to a whole percentage from 1 to 100.
- Show **Approaching limit** on the Home account card and in budget details when recorded expenses reach the warning threshold. Reaching the full budget also qualifies as approaching the limit. Show **Over budget** when expenses exceed the budget, with that status taking precedence.
- Calculate spending from recorded expenses. Income and unpaid bills do not lower or increase spending for this alert. A zero budget shows an over-budget alert only once it has spending.
- Update or clear the status as expenses or the budget amount change. Turning the switch off removes the alert label and stops new notifications for that budget. Existing balance and transaction information remains available.
- Offer **Budget alert notifications** in Settings on Android, iOS, and macOS. The switch defaults to on when no preference is saved, and delivery requires system notification permission. In-app alerts work independently.
- Check the current month after saving spending or budget changes and when the app starts or resumes. Turning notifications on also checks current spending. An already over-budget account sends the over-budget alert first.
- Deliver each alert level at most once per budget per month, including across app restarts. An over-budget notification suppresses a lower-level notification for the rest of that month. Notification text omits budget names and amounts.

## Data and compatibility

Store a nullable warning percentage with each budget account. A missing value means alerts are off, including for accounts migrated from older databases. Monthly rollover copies the setting to the new budget and starts it with the new period’s spending, including any expense automatically recorded for an existing auto-deduction budget. Past periods keep their original setting when the current budget is edited. Notification preferences and current-month delivery history are stored on the device. Alerts work offline and require no server.

## Account list balance colors

Home account rows show the remaining balance in orange when it is positive and at most 20% of a positive budget, and in red at zero or below. Other balances use the theme’s primary color. This display uses the account’s existing balance, works offline for existing and new accounts, and is independent of spending alert preferences. For a budget of 100, verify the colors at 20.01, 20, 0, and −0.01.

## Account list alert shortcut

Each current account row has a bell icon immediately before its three-dot menu. The icon indicates whether the alert is enabled and opens the existing alert controls for that account. Saving updates only its alert threshold and checks whether a notification is due under the existing permissions and delivery rules. This uses the existing account data offline. Historical accounts retain their saved alerts. Verify enabling, changing, disabling, and canceling from the bell.

## Acceptance checks

- Enable alerts at 80% on a budget of 100. At 79.99, no alert appears. At 80, both Home and budget details show Approaching limit. At 100.01, both show Over budget.
- Reduce or delete an expense so spending falls below the threshold. The alert clears. Recording income alone does not clear an expense alert.
- Change the warning threshold, cancel an unsaved change, or turn alerts off. Only saved changes affect the displayed status.
- Roll over into the next month. The warning percentage is retained, and the prior month's alert does not carry into an ordinary budget with no new spending.
- Upgrade an existing database. Recorded expenses and account balances remain intact, with alerts off until enabled.

- Enable system permission and the Settings switch. Reach the warning threshold, then exceed the budget. Verify both device alerts, then edit spending and restart the app to verify there are no duplicates.
- Deny permission or disable the Settings switch and verify in-app indicators still work. Verify the monthly reset and that bill reminders can be controlled independently.

Notification settings are stored in the app’s local database. Existing device preferences are carried over when readable.

## Verification

The Flutter unit and widget suite passed with 26 tests. Native integration checks covered the database upgrade, warning and over-budget labels, alert clearing after expense edits and deletion, canceling threshold edits, disabling alerts, and monthly rollover. The iPhone simulator also verified saving the alert setting from the Add Budget form.

The macOS integration suite passed all three tests, including a simulated notification channel that checked permission denial, both alert levels, duplicate refreshes, persisted delivery history, and monthly reset. System banner delivery was not verified.

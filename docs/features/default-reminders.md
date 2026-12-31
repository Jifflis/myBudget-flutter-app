# Reminders enabled by default

Default **Bill reminders** and **Budget alert notifications** to on when the device has no saved preference. Preserve explicit choices, including choices imported from legacy device preferences. The app requests system notification permission once when Home first opens with either setting enabled. If permission is denied, the app remains usable and delivers no notifications. An explicit change in Settings can still request permission.

New budget accounts start with **Spending alerts** off, including when reopening the Add Budget form. Turning alerts on in a new draft offers an 80% threshold. Existing budgets keep their thresholds or disabled state.

Settings and permissions remain local to the device. The app reuses the existing preferences table and requires no database migration or network connection.

Verify the notification defaults, preservation of saved off settings, and no repeated startup prompt after denial. Verify that a new budget starts with Spending alerts off and that turning it on offers an 80% threshold.

Verification: All 45 Flutter tests and three macOS budget-alert integration tests passed. The integration tests used a simulated notification permission channel. Native permission prompts and delivery were not checked on a physical device.

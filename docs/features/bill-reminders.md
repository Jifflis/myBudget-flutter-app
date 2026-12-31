# Bill reminders

## Goal

Notify users about unpaid recurring bill installments seven days before they are due, three days before, on the due date, and daily after the due date until paid.

## Behavior

- Offer a **Bill reminders** switch in Settings. Reminders default to on when no preference is saved. System permission is requested once at startup or when the user explicitly enables reminders.
- Schedule local notifications at 9 AM in the device's local time. Combine all installments that need attention on the same date into one notification, with counts for each reason. The notification omits bill names and amounts.
- Count an existing unpaid installment even if its schedule is paused. A paused schedule creates no reminders for future installments that have yet to be generated.
- Project future dates for active schedules without creating installment records simply to send a reminder. An advance-paid installment is excluded, and reversing a payment restores its remaining reminders.
- Refresh the schedule at launch, on resume, and after changing schedules, recording a payment, or deleting a linked payment. Disabling reminders cancels outstanding bill notifications. The app does not replay reminders whose scheduled time has already passed.
- Support Android, iOS, and macOS. Queue up to 60 days at a time, with at most one request per date. Opening the app extends the queue. Android can deliver inexact alarms later than the requested time.

## Data and offline behavior

Store notification preferences on the device. Bill data and notification scheduling stay local. Use a stable notification identifier per calendar date so refreshing the queue replaces outdated notifications without creating duplicates. Existing bills become eligible when reminders and system permission are enabled, and their data stays intact.

## Acceptance checks

- A due date schedules reminders on the advised three dates and on each overdue day within the scheduling window.
- Multiple bills requiring attention on the same day appear in one notice.
- A payment removes the installment's pending reminders, including after an early payment. Reversal restores future reminders.
- Pausing a schedule removes notices for projected installments and keeps reminders for existing unpaid installments.
- Deleting a schedule removes its projected and existing installments from the reminder queue on refresh.
- Refreshing the same inputs results in the same queue. Denied permission or opt-out leaves the app usable and sends no bill notifications.

- If the saved setting cannot be read, show an error and a Retry action so the control can recover without leaving Settings.

Notification settings are stored in the app’s local database. Existing device preferences are carried over when readable.

## Verification

The Flutter suite passed with 23 tests, including reminder dates, the daily queue limit, and grouping. The macOS SQLite integration tests verified that projections leave the installment table unchanged and that paying, pausing, and reversing an installment updates reminder eligibility. The macOS build, iOS simulator build, and Android merged-manifest check passed. Timed delivery on a physical device was not exercised.

The Flutter suite passed with 27 tests after adding a widget regression check for a failed settings read, a successful retry, and enabling the switch.

The notification storage change passed the 27-test Flutter suite and three macOS integration tests covering database upgrade and local notification state.

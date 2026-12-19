# Upcoming bills window

Upcoming bills show unpaid, unskipped installments due today through 10 calendar days from today, inclusive. In Settings, Upcoming bills lets the user save a window from 0 to 365 days. Zero shows only bills due today. The Upcoming tab identifies the window when there are no matching bills. Overdue installments have their own tab.

The setting is stored locally and works offline. Existing installations default to 10 days without a database migration. The upcoming window may cross month or year boundaries. Viewing future bills does not advance the generation cursor or change reminder timing. Future installments can still be paid, edited, or skipped.

The Upcoming and Overdue tabs display a badge when their list has at least one entry. The Upcoming count uses the saved window. Counts refresh with the lists after bill changes.

Home shows a bill shortcut under the current cycle's Regular tab totals when open installments are overdue or fall within the saved Upcoming window. Its count includes bills linked to either account type, and tapping it opens Bills. It is hidden when no bills need attention and on the other Home tabs or historical cycles.

Upcoming cards are ordered from the nearest due date, with ties sorted by bill name. Each card shows a highlighted calendar-day countdown, including **Due today** and **1 day left**. Bills due today have the strongest highlight, and bills due within the next three days have a separate highlight. The card also shows the estimated amount, due date, and linked budget, with compact buttons for **Mark as paid**, **Edit amount**, and **Skip installment**.

Overdue cards use the same layout and buttons. They show a highlighted label such as **1 day overdue** or **5 days overdue**, with the oldest due dates first.

## Acceptance checks

- With the default, show bills due today and 10 days from today, including when the window crosses a month boundary. Exclude bills due 11 days out.
- Save a different window, revisit Bills, and verify that it uses the saved value after restart.
- Verify that overdue, paid, and skipped installments stay in their respective tabs.
- Verify the Upcoming order and day-count labels, the Overdue badge, and direct access to all three installment actions on both lists.
- Verify the Home shortcut counts due-soon and overdue bills on the current Regular tab, stays visible when searching or when there are no Regular accounts, and opens Bills. Check that it is absent on other tabs and historical cycles.

## Verification

All 47 Flutter unit and widget tests and four macOS recurring-installment integration tests passed. The new integration test covers inclusive month-boundary dates, editing a future installment, and skipping it. The settings flow has yet to be verified on an Android device.

The macOS bill workflow also verified **Due today**, singular and plural countdowns, nearest-first Upcoming order, and the **1 day overdue** label. It exercised the compact **Edit amount** and **Mark as paid** actions.

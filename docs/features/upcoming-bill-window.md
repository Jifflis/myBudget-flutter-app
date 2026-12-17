# Upcoming bills window

Upcoming bills and the Home bill shortcut show unpaid, unskipped installments due today through 10 calendar days from today, inclusive. In Settings, Upcoming bills lets the user save a window from 0 to 365 days. Zero shows only bills due today. The Upcoming tab identifies the window when there are no matching bills. Overdue installments retain their own tab and still count toward the Home shortcut.

The setting is stored locally and works offline. Existing installations default to 10 days without a database migration. The upcoming window may cross month or year boundaries. Viewing future bills does not advance the generation cursor or change reminder timing. Future installments can still be paid, edited, or skipped.

The Upcoming and Overdue tabs display a badge when their list has at least one entry. The Upcoming count uses the saved window. Counts refresh with the lists after bill changes.

## Acceptance checks

- With the default, show bills due today and 10 days from today, including when the window crosses a month boundary. Exclude bills due 11 days out.
- Save a different window, revisit Bills and Home, and verify that both use the saved value after restart.
- Verify that overdue, paid, and skipped installments stay in their respective tabs.

## Verification

All 47 Flutter unit and widget tests and four macOS recurring-installment integration tests passed. The new integration test covers inclusive month-boundary dates, editing a future installment, and skipping it. The settings flow has yet to be verified on an Android device.

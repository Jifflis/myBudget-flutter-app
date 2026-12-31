# My Budgeter functionality guide

My Budgeter keeps budget accounts, transactions, bills, and reports on the device. Start by choosing a currency, create a budget account, and record an expense or income entry against it. The figures in Home and Reports update from your recorded activity.

- [Getting started](#getting-started)
- [Budget accounts and Home](#budget-accounts-and-home)
- [Budget cycles](#budget-cycles)
- [Transactions](#transactions)
- [Spending reports](#spending-reports)
- [Recurring bills](#recurring-bills)
- [Alerts and reminders](#alerts-and-reminders)
- [Currency and App Lock](#currency-and-app-lock)
- [CSV export](#csv-export)
- [Backup and restore](#backup-and-restore)
- [Storage, diagnostics, and planned features](#storage-diagnostics-and-planned-features)

## Getting started

1. On first launch, open **Currency** and search by name or code to choose your currency.
2. Optionally select **Set up App Lock** on a supported device. You can also enable it later in Settings.
3. Select **Continue** to save your choices. Follow the three-step tutorial or select **Skip tutorial** to open Home. If saving fails, retry with the same currency selection.
4. From **Home**, select **Add budget**, create an account such as Groceries, and choose its type. Open the account from its Home tab to start a transaction.

| Tab | What you can do |
| --- | --- |
| Home | Review Regular, Occasional, and Inactive accounts, and search within each tab. |
| Transactions | Record and review transactions, search and filter, open Reports, and export CSV. |
| Bills | Manage recurring schedules and track individual installments and payments. |
| Settings | Change the upcoming bill window, notifications, backup and restore, budget cycle, currency, App Lock, and the My Budgeter guide. |

Select a tab in the main menu to go straight to its main screen. Selecting the current tab closes any child screens in that tab.

[Onboarding](features/onboarding-design.md) · [Biometric setup](features/onboarding-biometrics.md) · [Startup screen](features/startup-splash.md)

## Budget accounts and Home

Use **Regular** for expenses you plan for in most budget cycles, such as groceries, utilities, and commuting. The amount can vary from cycle to cycle. Use **Occasional** for infrequent expenses, such as a planned trip, an appliance replacement, or an unexpected repair.

If you budget $500 for groceries, the next cycle starts again with $500. If you set aside $1,000 for a trip and spend $300 on flights, the next cycle starts with $700 available in the trip account. Occasional accounts carry over any shortfall as well. Edit the current budget when you want to set aside more money. Use **Bills** to schedule a recurring expense.

- **Create.** Choose **Add budget**, enter an account name and budget amount, select **Regular** or **Occasional**, and review the optional spending-alert threshold before saving. Accounts created before account types were introduced start as Regular. Saving a new account opens its tab.
- **Review.** The **Regular** and **Occasional** tabs each show the budget, income, expenses, and balance for their active accounts in the selected cycle. Inactive accounts with activity in that cycle remain in their type tab as disabled gray rows and are excluded from the totals. The current cycle's Regular tab also shows a bill shortcut below its totals when an installment is overdue or due within the Upcoming bills window; tap it to open Bills. Creating an account or adding a transaction moves that account to the top of its tab. The remaining balance turns orange when it is positive and at most 20% of a positive budget, and red at zero or below. The balance color and spending alert have separate rules.
- **Search.** Select **Search accounts** and enter part of a name. Matching ignores case and surrounding spaces. The selected tab's totals stay visible while you search. Close search to restore the full tab list. Changing cycles also closes search.
- **Record.** Tap the body of a current-cycle account to start a transaction with that account selected. The account activity screen also has **Add transaction**.
- **Update or delete.** Open the account’s three-dot menu and select **Update**. Edit its name, type, budget amount, or alert settings, then save. Use **Cancel** to discard edits. The account detail screen offers **Delete** with confirmation. Deleting a budget removes transactions attached to that budget record and can affect linked bills.
- **Make inactive.** Open the account’s three-dot menu and select **Make inactive**. Accounts with transactions dated in the selected cycle keep their position in their Regular or Occasional tab as disabled rows. The **Inactive** tab shows inactive accounts without transactions in that cycle. All inactive rows have an **Inactive** badge, lighter text, and a gray wallet icon and balance. They keep their history and are unavailable for new transactions or bill payments. To reactivate an account, open its three-dot menu in the current cycle and select **Reactivate**.
- **Review account activity.** Open the three-dot menu and select **View transactions**. The screen lists income and expenses and totals them for the selected range. Choose **Current cycle**, **Last cycle**, **Last 30 days** including today, or an inclusive custom **Date range** through today. Ranges can span cycles and follow the same budget across its copies. Open a row for details and return to the same filter. An empty range shows zero totals, and a failed load offers a retry.
- **Review history.** Use **Previous cycle**, **Next cycle**, and **Current cycle** to browse Home. Historical account rows are read-only on Home.

Regular accounts with legacy **Auto-deduction** can retain their automatic expenses at rollover or turn the setting off for future periods while keeping recorded expenses. Updating the amount with legacy auto-deduction active can replace the system-generated expense for the active budget. Occasional accounts carry their balance without generating a legacy automatic expense.

[Account types](features/account-types.md) · [Inactive accounts](features/inactive-accounts.md) · [Create accounts](features/home-create-account.md) · [Account menu](features/budget-account-menu.md) · [Direct transaction entry](features/add-transaction-from-account.md) · [Search](features/home-account-search.md) · [Sort order](features/home-account-order.md)

## Budget cycles

From **Settings → Budget cycle**, choose a monthly start day from 1 to 31. The default is the 1st. Review the current period, any transition period, and the next regular period. Save the change, or revise or cancel it before it takes effect.

Changes begin after the active period ends. For example, changing from the 1st to the 15th during June leaves June 1–30 intact, creates a July 1–14 transition, and starts the next regular cycle on July 15. If the requested start day falls past the end of a shorter month, the cycle starts on the last day of that month and returns to the requested day when it exists.

Opening or resuming the app catches up missing cycles. Regular accounts restart with their full budget, and Occasional accounts start with their closing balance from the prior cycle. The same rules apply to transition periods. Both types carry alert thresholds forward and start with fresh income and expense totals. Opening balances are set when a cycle is created. For expenses across cycles, use **View transactions → Date range**. Home, cycle-based Transactions, Reports, and spending alerts use the saved period boundaries. When a dated entry requires a budget copy for its period, choose an eligible date or budget if that copy is unavailable. Recurring bill dates follow each schedule's own calendar rules.

[Custom budget cycles](features/custom-budget-cycles.md)

## Transactions

### Add, edit, duplicate, and delete

1. Select **Add transaction** from Transactions, or open it from an active account in the current cycle. Transactions defaults to the last successfully used active account, then the first available account. Entry from a specific active account selects that account. If the list is empty, add a budget account or reactivate one from Home.
2. Select **Expense** or **Income**, enter the amount, and review the budget and date. Add remarks if needed.
3. To add labels, expand **Category and tags** and enter a free-text category or comma-separated tags. Labels match across budgets without regard to case. Entries without a category appear as **Uncategorized** in spending reports.
4. Select **Save**. Open the entry from Transactions or account activity to review it.

In **View Transaction**, choose **Edit** to update a regular entry, including its category or tags. Clear a label field to remove it. Choose **Duplicate** to start a separate draft with today’s date and the original amount, type, remarks, category, and tags. If the original budget has a current copy, the draft selects it. Otherwise, choose an available budget. A system-generated remark is cleared when copying an automatic entry. Select **Delete** and confirm to remove a transaction. Linked bill payments use the correction flow under [Recurring bills](#recurring-bills).

### Browse, search, and filter

- Transactions opens on the current budget cycle. Use the date selector or arrows to move between periods. Open **Filters** to switch between **Day** and **Budget cycle**, choose a date, or jump to **Today**. Choose **Apply filters** to save your selection. **Reset** selects the current budget cycle, **All accounts**, and no category or tag.
- Use **Search transactions** in the app bar to match remarks, account names, or amounts in the selected period. Partial text, case-insensitive names, and formatted amounts are supported. The query stays active when you change periods or return from editing. Closing search clears the query.
- In **Filters**, use **Account type** to show **Regular**, **Occasional**, or **All accounts**. You can also choose a category or tag. These filters combine with text search, and the income and expense totals reflect the matching entries. An empty period and a search with no matches have separate messages. Use **Retry** if the period fails to load.

[Add Transaction form](features/add-transaction-design.md) · [Transaction details](features/view-transaction-design.md) · [Faster entry and duplication](features/faster-transaction-entry.md) · [List controls](features/transaction-list-controls.md) · [Search](features/transaction-search.md) · [Categories and tags](features/transaction-categories-and-tags.md)

## Spending reports

Open **More transaction actions → Reports** from the Transactions app bar. Use the period arrows to select a budget cycle. The report shows recorded income and expenses, compares spending with the preceding cycle, and identifies transition periods in the comparison. Choose a category or tag to filter the report across budgets.

Review expense totals under **Spending by category**, including **Uncategorized**, and **Spending by budget**. Select a budget to see its expenses for the displayed period. If you edit or delete an entry, the report reflects the refreshed transaction data. To reconcile totals, use the same period and label filter in Transactions.

[Monthly spending report](features/monthly-spending-report.md) · [Categories and tags](features/transaction-categories-and-tags.md)

## Recurring bills

A **schedule** defines the bill’s name, linked budget, default amount, and due dates. An **installment** is one occurrence. A **payment** records an expense for that installment. Each installment has an independent status, so multiple overdue installments can coexist with the next upcoming bill.

Bill cards label an inactive linked account with **Account inactive**. The schedule and installments stay visible; reactivate the account or edit the schedule to link an active account before recording a payment.

### Set up and find bills

Open **Bills → Add bill** and enter the name and amount. In **Budget account**, type part of an account name and select a suggestion, or keep the preselected account. Choose the frequency and first due date, then save. Weekly schedules keep the original weekday. Monthly, quarterly, and yearly schedules keep the preferred day, using the last day of shorter months when necessary. For example, a monthly schedule anchored on March 31 is due April 30 and May 31. A yearly February 29 schedule uses February 28 in non-leap years.

| View | What it shows |
| --- | --- |
| Upcoming | Open installments due from today through the configured window, inclusive. |
| Overdue | Open installments due before today. |
| Paid | Installments with a recorded payment. |
| Skipped | Installments skipped individually, with a restore action. |
| Paused | Schedules with future generation paused. |
| Schedules | Schedule management, including editing, advance payment, and pause or resume when available. |

In **Settings → Upcoming bills**, choose 0–365 days. The default is 10 days and 0 shows installments due today. Upcoming lists the nearest due dates first and shows a highlighted countdown. Overdue lists the oldest due dates first and shows how many days each bill is overdue. Both tabs show counts when nonempty and have compact buttons for paying, editing the amount, and skipping. Reminder timing follows the reminder schedule.

### Manage installments and payments

- **Mark as paid.** Open an unpaid installment and confirm the actual amount and payment date. The expense uses the budget for that payment date, even when the installment is due in another cycle. If there is no eligible budget for the chosen date, the installment stays open. Each installment can have one active payment.
- **Pay in advance.** Open an active schedule under **Schedules**, select **Pay in advance**, then choose the installment and confirm the payment details. For a July bill paid in June, the installment appears in Paid and the expense appears in June.
- **Edit schedule.** In **Schedules**, select **Edit schedule** to update the bill name, linked budget, or Autopay. This is where you can edit both active and paused schedules. Set the frequency and first due date in **Add bill**.
- **Edit amount.** Choose **This installment only** or **This and future installments**. Earlier installments and paid amounts keep their history.
- **Skip and restore.** Use **Skip installment** to move an open installment to Skipped while leaving the schedule active. Choose **Restore installment** before recording a payment on it.
- **Pause and resume.** Pausing stops future installment generation. Existing obligations and payments remain visible. Resuming starts generation again for scheduled dates from resumption.
- **Delete a schedule entered by mistake.** In **Schedules** or **Paused**, select **Delete schedule** and confirm. This removes its unpaid and skipped installments. You can then add the bill again with the correct frequency and first due date. If the schedule has payment history, pause it instead.
- **Correct a payment.** Open the linked transaction from transaction history and delete it to reverse the expense and reopen the installment. Record the corrected payment from Bills.

### Autopay

Enable **Autopay** on a schedule for a bill paid by an outside provider. My Budgeter records a local expense dated on the due date. The provider handles the actual transfer. Automatic recording applies to eligible installments due from the date the setting is enabled. Previously overdue installments can still be paid manually.

The app checks on launch, resume, and a day change while open, and catches up after reopening. Paused, skipped, paid, and reversed installments are excluded from automatic recording. Resuming a paused autopay schedule starts eligibility from the resume date. If a linked budget is missing or incompatible, the affected installment stays open for review. Existing schedules start with autopay off unless enabled.

[Installments and payment history](features/recurring-bill-installments.md) · [Frequencies and skipping](features/flexible-recurring-bills.md) · [Upcoming window](features/upcoming-bill-window.md) · [Autopay](features/recurring-bill-autopay.md)

## Alerts and reminders

### Spending alerts

New budget accounts start with **Spending alerts** off. Turn them on when creating a budget to start at 80%, or choose **Update** from an existing account’s Home menu to change its saved setting. Choose a whole percentage from 1 to 100 or turn alerts off.

**Approaching limit** appears when expenses reach the threshold through the full budget amount. **Over budget** appears once expenses exceed the budget. A zero budget becomes over budget when it has spending. Income and unpaid bills leave the recorded expense total unchanged. Editing or deleting expenses, updating the budget amount, or changing the threshold can clear the status. In-app indicators are independent of system notification permission.

**Settings → Budget alert notifications** defaults to on. With permission, the device can issue each alert level once per account per cycle. An over-budget notice suppresses a later lower-level notice in the same cycle. Each new cycle starts with fresh notification state.

### Bill reminders

**Settings → Bill reminders** defaults to on and is independent of spending alerts. With system permission, the app schedules local reminders around 9 a.m. device time for bills due in 7 days, in 3 days, today, and each day they remain overdue. Bills needing attention on the same day are grouped into one notice. The queue covers up to 60 calendar days and is refreshed as the app runs and bill states change. On Android, system scheduling can delay delivery.

Paid and skipped installments leave the reminder queue. Reversing or restoring an installment can make it eligible again. Pausing a schedule suppresses reminders for future projections while keeping reminders for existing unpaid installments. If a Settings control fails to load, use its retry action. Review the device’s notification permissions if both controls are enabled and system banners are missing.

[Budget alerts](features/budget-alerts.md) · [Bill reminders](features/bill-reminders.md) · [Default notification settings](features/default-reminders.md)

## Currency and App Lock

**Settings → Change currency** lets you search by currency name or code and save your preference. Existing amounts keep their numeric values. Home displays the currency symbol when available and can fall back to the code. CSV includes the selected currency code.

**Settings → App Lock** sets a six-digit passcode. Confirm the passcode and save the recovery code somewhere separate from the device before acknowledging it. App Lock locks whenever the app fully restarts. Under **When to lock**, choose **Right away**, **After 1 minute**, or **After 5 minutes** for the time away before re-locking when you return to the app. New setups default to five minutes. On supported devices with enrolled biometrics, enable Face ID or fingerprint unlock and confirm with the device prompt. The passcode remains available if biometrics fail or are canceled.

On the Home totals card, tap the eye icon beside **Balance** to mask or reveal the Balance, Budget, Income, and Expenses values. The labels and card remain visible. Your choice is saved on this device and applies to both account tabs and all cycles. In Settings, turn on **Require passcode to reveal amounts** to protect the reveal action with the App Lock passcode. App Lock must be set up first. Masking amounts never requires the passcode, and failed reveal attempts use the same retry limit as App Lock.

Enter your current passcode to save settings or turn off App Lock. Select **Change passcode** to reveal the new passcode fields; leave them hidden to keep your current code. Turning off App Lock requires confirmation. If you forget your passcode, use the recovery code at the lock screen to set a new one. After five consecutive failed passcode or recovery attempts, a waiting period applies and survives app restarts. If both codes are lost, access requires a previously exported backup and a separate fresh installation. App Lock protects access through the interface. SQLite data and exported backup files remain unencrypted by App Lock.

[Home currency display](features/home-currency-symbol.md) · [App Lock and recovery](features/app-lock.md)

## CSV export

| Where to export | Included transactions |
| --- | --- |
| **Transactions → More transaction actions → Export CSV** | The inclusive export date range through today, optionally restricted to one budget across cycles. The range defaults to the selected day or cycle. |
| **Account activity → Export CSV** | Transactions in that budget’s active activity range. |
| **View Transaction → Export CSV** | The open transaction. |

The Transactions export has its own date and budget filters. Adjust the date range before choosing a budget, since a range change resets the selector to **All budget accounts**. App-bar search and label filters leave the CSV export selection independent. Choose a destination in the platform save picker. Empty ranges produce a message, and read or save failures can be retried.

The UTF-8 file includes date and time, account, type, amount, currency code, remarks, category, and tags. CSV is for reviewing transaction rows in another tool. Use the versioned JSON backup for restoration.

[CSV transaction export](features/csv-transaction-export.md)

## Backup and restore

Open **Settings → Backup and restore** on Android, iOS, or macOS.

1. Select **Export backup** and choose where to save the JSON file. It contains unencrypted financial records, including the local profile, budget history, transactions and labels, portable settings, cycle rules, recurring bills, installments, and payment history.
2. Select **Choose backup to restore**. The app validates the file and previews the backup date and counts for budgets, transactions, recurring bills, and installments.
3. Confirm **Replace local data** only when you want the backup to become the device’s dataset. The app saves a private recovery copy of the current data before replacing it in a single database transaction.
4. After replacement, the app refreshes its active data and reminder schedules. Use **Restore latest recovery copy** to recover the preceding dataset, or **Export latest recovery copy** to save a separate file.

Current exports use format version 5. Versions 1–5 can be restored. Version 1 uses the default calendar-month cycle. Versions 1–2 predate transaction labels, versions 1–3 predate flexible bill fields, and versions 1–4 restore with autopay off. Files over 32 MiB, invalid files, unsupported versions, and recovery-copy write failures stop the restore before replacing data. App Lock credentials and notification preferences and delivery history belong to the destination device and stay outside the portable backup.

[Backup and restore](features/backup-restore.md)

## Storage, diagnostics, and planned features

Budgeting, entry search, reports, exports, alerts, reminders, and bill recording use local data. The app stores budget records and settings in SQLite, upgrades existing data through database migrations, and keeps App Lock verifiers in operating-system secure storage. To move records between installations, export a backup and restore it on the destination.

The app records startup, navigation, operations, and failures with fixed descriptions. Diagnostics exclude entered financial values, free-text input, credentials, and exception contents. Native builds with an App Logger key can queue events offline and deliver them on reconnection. Builds without a key use local diagnostics. See the logging spec for configuration and the list of successful actions.

Optional online accounts and sync, balance forecasts, savings goals and sinking funds, and partial bill payments are future work.

[Application logging](features/application-logging.md) · [Roadmap](../ROADMAP.md)

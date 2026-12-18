# Inactive budget accounts

Use the account's three-dot menu on Home to make it inactive or reactivate it. The **Inactive** tab shows accounts with a transaction dated within the selected cycle. Its rows are searchable and show an **Inactive** badge, lighter text, and a gray wallet icon and balance. In the current cycle, choose **Manage inactive accounts** to find and reactivate any inactive account. Status applies across cycles. Inactive balances and transaction history remain available, and the Regular and Occasional totals include only active accounts.

Only active accounts can receive new transactions or bill payments. Inactive accounts remain linked to their bills, and installments stay open until they can be paid. At rollover an inactive Regular account keeps its budget amount, and an inactive Occasional account keeps its closing balance. Neither posts a legacy automatic deduction while inactive.

The status is stored locally and included in backups. Upgrades and older backups default existing accounts to active. All actions work offline.

Verify that deactivation removes the account from new transaction and bill selection, preserves account history, and survives restart. Check that inactive accounts appear only in cycles where they have dated activity. Reactivate a hidden account and confirm it can receive a transaction again. Check that rollover preserves status and that a backup retains it.

All 52 unit and widget tests passed, along with the macOS inactive-account, backup, and custom-cycle integration tests. The updated Home screen was checked on the iPhone simulator. The simulator account data was left in place for manual testing.

# Inactive budget accounts

Use the account's three-dot menu on Home to make it inactive or reactivate it. Inactive accounts with a transaction dated within the selected cycle keep their position in their **Regular** or **Occasional** tab. Their rows cannot start a new transaction and show an **Inactive** badge, lighter text, and a gray wallet icon and balance. The **Inactive** tab shows inactive accounts of either type that have no transaction dated within the selected cycle. Its rows are searchable and use the same disabled appearance. Use **Reactivate** from an inactive account's three-dot menu in the current cycle. Status applies across cycles. Inactive balances and transaction history remain available, and the Regular and Occasional totals include only active accounts.

Only active accounts can receive new transactions or bill payments. Inactive accounts remain linked to their bills, and installments stay open until they can be paid. At rollover an inactive Regular account keeps its budget amount, and an inactive Occasional account keeps its closing balance. Neither posts a legacy automatic deduction while inactive.

The status is stored locally and included in backups. Upgrades and older backups default existing accounts to active. All actions work offline.

Verify that deactivation removes the account from new transaction and bill selection, preserves account history, and survives restart. Check that an inactive account with dated activity remains disabled in its account-type tab, while one without dated activity appears in Inactive for the selected cycle. Confirm neither is included in active totals or can start a transaction. Reactivate an account and confirm it returns to its account-type tab and can receive a transaction again. Check that rollover preserves status and that a backup retains it.

All 52 unit and widget tests passed, along with the macOS inactive-account, backup, and custom-cycle integration tests. The updated Home screen was checked on the iPhone simulator. The simulator account data was left in place for manual testing.

For the revised tab placement, the Home widget test passed with inactive accounts both with and without cycle activity and confirmed active-only totals. Targeted Dart analysis passed, and the running iPhone app hot restarted. A fresh simulator screenshot could not be captured because CoreSimulatorService disconnected; the revised layout still needs a visual check on the simulator.

The Home widget test also confirmed that the current cycle's Inactive tab has no separate management button. Targeted Dart analysis passed, and the app hot reloaded after removing the button and dialog.

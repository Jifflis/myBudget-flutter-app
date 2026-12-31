# Account types on Home

Regular accounts group expenses users expect to budget for in most cycles. Groceries, utilities, and commuting fit this group even when the amounts vary. Occasional accounts group infrequent expenses, including planned purchases such as a trip and unexpected costs such as a home repair.

Choose **Regular** or **Occasional** when creating or editing a budget account. Home has three tabs for the selected cycle. Regular and Occasional show active accounts of their type plus disabled inactive accounts of that type with a transaction dated within the cycle. Their budget, income, expenses, and balance totals include only active accounts. Search filters rows in the selected tab while the totals still describe the active accounts in the entire tab.

Tap the eye icon beside Balance in the Home totals card to mask or reveal all four monetary values. The labels and card remain visible. The preference is stored locally and applies across cycles and both account tabs. Settings has a separate **Require passcode to reveal amounts** option. App Lock must be set up to enable it; when active, revealing masked values requires the App Lock passcode while masking them does not.

The current cycle's Regular tab shows a bill shortcut below its totals when at least one open installment is overdue or due within the configured Upcoming bills window. The shortcut counts bills across account types, opens Bills, and remains visible even if the Regular account list is empty or filtered by search. It is absent from historical cycles and the Occasional and Inactive tabs.

The Inactive tab shows inactive accounts of either type without a transaction dated within the selected cycle. Accounts with a transaction keep their position in their type tab when made inactive. Reactivate an account from its three-dot menu in the current cycle. Inactive accounts retain their type and history.

Accounts and backups created before account types were introduced default to Regular. The type is stored locally and included in backups and cycle rollover. Editing the type changes the current cycle and subsequent copies. Historical cycles retain the type recorded in each cycle.

The Occasional label uses the existing stored value, so accounts and backups created under the previous label retain their classification without a database migration.

## Rollover

Regular accounts restart each cycle with their configured budget. Occasional accounts use the previous cycle’s closing balance as the new opening budget. For example, a trip with a $1,000 budget and $300 in expenses starts the next cycle with $700 available. Zero and negative balances carry forward too. Edit the new cycle’s budget to add funds or cover a shortfall.

Each cycle starts with fresh income and expense totals. Use **View transactions → Date range** to total recorded activity across cycles. Occasional accounts do not post a legacy automatic expense at rollover. The new rule applies when a cycle copy is created, including transition periods and catch-up rollovers. Existing cycles keep their opening amounts, even if someone later edits an older transaction. Deactivation preserves the Occasional balance so it is available on reactivation.

Verify that changing the selected tab switches both the account list and active totals, search leaves the tab totals intact, and deactivating or reactivating an account updates the appropriate tab and totals. Check that inactive accounts with activity stay disabled in their type tab and those without activity appear in Inactive. Verify the bill shortcut appears only on the current Regular tab when a bill needs attention and opens Bills. Verify creation, editing, rollover, and backup compatibility.

All 53 Flutter unit and widget tests passed. Native macOS integration tests verified account type selection and editing, rollover, and backup compatibility. The iPhone simulator displayed the new tabs after upgrading an existing database.

The rollover regression test verified that Regular accounts reset, Occasional balances carry forward across repeated rollovers, and backdated expenses appear in the dated cycle and cross-cycle totals.

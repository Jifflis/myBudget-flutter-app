# Home account order

Within each Home tab and selected cycle, order accounts by the most recent account creation or transaction save. A newly created account starts at the top of its type’s tab. Saving a new transaction moves its account to the top of that tab, even when the transaction is backdated. Edits preserve creation timestamps. Deleting a transaction lets the next most recent event determine the account's position.

Sorting uses existing local account records, works offline, and requires no migration. Search keeps the same order for matching accounts.

Making an account inactive does not change its sort position. An account with a transaction dated in the selected cycle stays in its Regular or Occasional tab at the same position. An inactive account without a transaction in that cycle appears in the Inactive tab.

Verify by adding an account while another account has recent activity. Check that the new account appears first, then add a backdated transaction to the older account and check that it moves to the top. Repeat both actions within the same second and check the order after reopening Home.

Make an account in the middle of either type tab inactive after recording a transaction for it in the current cycle. Verify it stays between the same rows. Make a second account inactive without recording any transactions in that cycle and verify it moves to Inactive.

All 52 Flutter tests passed. SQLite checks covered cycle filtering, backdated entries added within the same second as an account, and transaction deletion. The Home flow was not run on a device.

The inactive account ordering change compiled and hot reloaded on macOS. The row position and tab placement still need a manual check.

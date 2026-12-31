# Transactions list controls

Keep **Search transactions** and **Add transaction** in the app bar. Place **Reports** and **Export CSV** in **More transaction actions**. Keep the selected date or range and period arrows above the totals and list.

Transactions opens on the current budget cycle, using its configured dates. **Filters** opens a sheet with the **Day** and **Budget cycle** options, a date picker, the account type filter, and the category or tag selector. **Today** chooses today’s daily view. **Reset** selects the current budget cycle and clears both the account type and category or tag. **Apply filters** commits the draft and closes the sheet. Dismissing it discards the draft. A dot on the Filters icon indicates an active account type, category, or tag.

Under **Account type**, choose **All accounts**, **Regular**, or **Occasional**. Each specific type uses the transaction's linked account for the selected period. Transactions with no linked account appear under All accounts. Account type combines with search and the category or tag filter, and totals reflect the matching transactions.

The filter sheet groups the period and account type controls and shows category or tag in a separate selector. The header, controls, and actions share the same side margins, with narrower margins on small screens. In Budget cycle mode, the date picker button displays the selected cycle. On short screens, the controls scroll while **Reset** and **Apply filters** stay visible at the bottom.

Verify that period navigation, search, filters, Reports, and CSV export are accessible. Check that totals reflect matching transactions and that an unsuccessful period load can be retried. The layout uses existing local data and requires no migration or network connection.

With transactions in both account types, apply each type and check that only its transactions contribute to the list and totals. Combine it with a search or label, then reset and apply to return to All accounts.

Open the sheet on a short screen and check that all filters can be reached by scrolling and both actions stay visible. Close the sheet after editing a draft and verify the applied filters are preserved.

System Back closes the open filter sheet or returns from a detail screen to the active tab's list. Verify this after opening and closing the sheet more than once, after switching tabs, and with the date picker open. Closing filters this way discards draft changes.

Selecting a main menu item closes the active tab's child screens and opens the chosen tab's main screen. From a transaction detail opened through Reports, select **Transactions** to return directly to the list. Check both the bottom menu and the desktop navigation rail, and verify that selecting a different tab opens its main screen.

The Flutter widget tests verified the CSV menu, search with the filter sheet, applying and discarding filter edits, matched totals, and retry after a failed load. The macOS integration test opened Reports from the new menu. A full rerun of the report workflow was blocked by low disk space.

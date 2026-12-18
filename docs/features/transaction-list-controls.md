# Transactions list controls

Keep **Search transactions** and **Add transaction** in the app bar. Place **Reports** and **Export CSV** in **More transaction actions**. Keep the selected date or range and period arrows above the totals and list.

**Filters** opens a sheet with the **Day** and **Budget cycle** options, a date picker, and the category or tag selector. **Today** chooses today’s daily view. **Reset** restores today and clears the category or tag in the sheet. **Apply filters** commits the draft and closes the sheet. Dismissing it discards the draft. A dot on the Filters icon indicates an active category or tag. Search and category or tag filters continue to combine.

Verify that period navigation, search, filters, Reports, and CSV export are accessible. Check that totals reflect matching transactions and that an unsuccessful period load can be retried. The layout uses existing local data and requires no migration or network connection.

The Flutter widget tests verified the CSV menu, search with the filter sheet, applying and discarding filter edits, matched totals, and retry after a failed load. The macOS integration test opened Reports from the new menu. A full rerun of the report workflow was blocked by low disk space.

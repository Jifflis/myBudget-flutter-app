# Transaction categories and tags

This is the first remaining 1.x feature. Give transactions an optional category and any number of comma-separated tags. Add and Edit can save or clear these fields, and Duplicate copies them into a fresh draft. Free-text labels are grouped case-insensitively across budget accounts. Existing records and automatically generated payments without labels count as Uncategorized.

In Add Transaction, expand **Category and tags** to see the optional fields. Collapsing the section preserves entered labels. In Duplicate Transaction the section starts open for review.

Transactions and Reports offer a category or tag filter for the selected period. Reports show expense totals by category, including Uncategorized. Filters apply across budgets and combine with transaction search. Clearing filters restores all entries in the period.

SQLite version 10 adds nullable category and tags columns to transactions. Tags are stored as a JSON string array. Backups include the fields in version 3, and versions 1 and 2 restore without labels. The feature works offline.

Verify creation, editing, duplication, clearing labels, filtering across two budgets, case-insensitive totals, and backup round trips with both older and labeled records.

Verification: All 39 Flutter tests passed. Targeted tests also verified editing and clearing labels, matching totals across two accounts, and combining label filters with text search. A SQLite check confirmed the migration preserves existing amounts and leaves old labels empty. The macOS backup integration test passed with labeled backups and version 1 and 2 imports. The new forms and Reports layout were not checked on a physical device.

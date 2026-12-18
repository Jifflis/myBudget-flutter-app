# CSV transaction export

In the Transactions app bar, open **More transaction actions → Export CSV** to export an inclusive date range, defaulting to the selected day or budget cycle up to today. Export all budget accounts or select an account from the range. The account filter follows the same budget across cycles. Changing the range resets the account selector to **All budget accounts**. The export has its own filters and includes every matching local transaction in the range.

**View Transaction** exports only the open entry using its app-bar download button. A budget account’s transaction history exports the entries in its active date range. Both open the platform save picker directly and use the same CSV columns as the Transactions export.


The CSV includes date and time, account, transaction type, amount, currency code, remarks, category, and tags. Rows are ordered by recorded date, with older transactions that lack a recorded date using their existing updated-date fallback. Use UTF-8, spreadsheet-friendly line breaks, and standard CSV quoting for commas, quotes, and multiline values. Prefix formula-like text with an apostrophe so spreadsheets handle it as text.

Use the platform file picker to save. Cancellation leaves the export dialog available. If the range is empty, show a message. Read and save failures can be retried. The feature works offline and needs no schema migration.

Verify date boundaries, filtering accounts across cycles, Unicode, formulas, commas and line breaks, and the resulting row count and amounts in a spreadsheet.

Verification: All 44 Flutter tests passed. These include exact CSV serialization, Unicode, multiline remarks, and the save dialog's cancel and retry behavior. The macOS SQLite integration test passed for inclusive date boundaries, fallback dates, and account filtering across cycles. The native save picker was mocked in the dialog test, and the exported file was not opened in a spreadsheet app.

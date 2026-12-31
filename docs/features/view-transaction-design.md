# View Transaction design

Opening a transaction from Transactions, Reports, or a budget account shows its amount, type, budget, date, and remarks in a read-only layout. Edit uses the same large amount field and Expense / Income selector as Add Transaction. Budget and date stack on narrow screens and share a row when there is room.

Edit retains the existing save workflow. Cancel discards edits and returns to the read-only details. Duplicate and Delete remain available. Linked bill payments show how to correct them and retain their existing restriction on editing. No database migration or network access is required.

## Acceptance checks

- Open an entry from the Transactions list at phone and desktop widths and inspect the amount and details.
- Edit the amount or type, cancel, and verify the original values. Edit again and save, then verify the list refreshes.
- Duplicate or delete the entry through the existing workflows. Confirm linked bill payments offer their existing correction flow.

## Verification

All 33 Flutter tests passed. The macOS and iPhone simulator workflows verified read-only details, cancel, save, deletion, and refreshed totals in a filtered list. The macOS entry workflow also verified historical date selection and duplication. The standalone macOS debug build passed.

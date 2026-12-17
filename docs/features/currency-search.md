# Currency search

Users can search the currency list during first-launch setup or from **Settings → Change currency**. Open the currency field, then enter part of a currency name or its ISO code. Matching ignores case and surrounding spaces. The list identifies the current selection, and a clear button restores the full list. When there are no matches, show a message while keeping search available.

Choosing a result returns to the original form with the new selection. Going back without selecting preserves the original choice. **Continue** or **Save currency** persists the selection through the existing flow. The picker searches the bundled list offline and needs no database migration.

## Acceptance checks

- Search by partial name and by code, including mixed case and surrounding spaces.
- Check the no-results message and clear the search to restore the list.
- Select a result and confirm the form shows the selected currency. Close the picker without selecting and confirm the previous choice remains.
- Confirm onboarding and Settings use the same picker, and currency persists when the respective form is saved.

## Verification

All 52 Flutter tests passed. The onboarding test covered partial-name and code queries, no results, clearing search, backing out, selecting a result, and preserving the selection after a save error. Settings uses the same picker and retains its existing save flow.

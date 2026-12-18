# Create a budget account from Home

When the current cycle’s Regular or Occasional tab has no active accounts, show a **Create account** button under its empty-state message.

The button opens Add budget with the selected tab’s type prefilled. Users can change the type before saving. Saving returns to Home, opens the new account’s tab, and refreshes its list and totals. Canceling leaves the original tab available. Form errors follow the existing Add budget flow.

Past cycles keep their read-only empty state. The feature uses the existing local account data and works offline without a migration or server dependency.

To verify, open an empty active tab in the current cycle, tap **Create account**, and cancel. Open the form again and confirm the type matches the tab. Change the type, save, and check that the new account appears at the top of the matching tab. Check that an empty past cycle has no creation button.

Verification: All 33 existing Flutter tests passed. The empty-state flow was reviewed in code and was not exercised on a device.

The macOS integration test also verifies that saving an Occasional account through the app’s named route returns the saved account type to the caller.

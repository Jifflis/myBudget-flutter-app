# Create a budget account from Home

When the current budget cycle has no accounts, show a **Create account** button under the empty-state message so users can create their first budget account from Home.

The button opens the existing Add budget form. Returning to Home refreshes the current cycle. Saving the first account returns directly to Home and replaces the empty state with the account list. Canceling leaves the empty state and button available. Form errors follow the existing Add budget flow.

Past cycles keep their read-only empty state. The feature uses the existing local account data and works offline without a migration or server dependency.

To verify, open Home with an empty current cycle, tap **Create account**, and cancel. Open the form again and save an account. Check that the account appears and the button disappears. Check that an empty past cycle has no creation button.

Verification: All 33 existing Flutter tests passed. The empty-state flow was reviewed in code and was not exercised on a device.

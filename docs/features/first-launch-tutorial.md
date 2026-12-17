# First-launch tutorial

After new users save their currency and optional App Lock setup, show three short steps. Explain how to create a budget account, add income or expenses, and find Bills and the full guide. Use the same control names as the app. The final action opens Home, ready for the user to create their first budget.

Users can go back between steps or skip to Home from any step. Keep the text and actions accessible on short screens and at larger text sizes. If saving the initial setup fails, keep the user on the setup form so they can retry.

Show the tutorial through the successful onboarding flow. The existing saved setup determines subsequent launches, including when a user closes the app during the tutorial. Existing installations open as usual. The tutorial is bundled with the app and requires no network, database migration, or sample records.

## Acceptance checks

- Complete setup on a fresh install and see the first tutorial step.
- Advance to the next steps, move back, and finish on Home.
- Skip from an earlier step and reach Home.
- Relaunch after setup or launch an existing installation and go directly to the app.
- Confirm the text and actions remain reachable at narrow widths with larger text.

## Verification

All 52 Flutter tests passed. Onboarding widget tests covered successful setup, moving forward and backward through the tutorial, finishing, skipping, and retrying a failed setup. They exercised the tutorial at 320 logical pixels wide and 130% text scale. The existing simulator installation restarted with its saved setup intact.

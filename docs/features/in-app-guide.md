# In-app guide

Open **Settings → My Budgeter guide** to read the functionality guide while using the app. The screen renders the same Markdown file linked from the repository README. Users can scroll through the guide, jump to a section from the contents, and return to Settings. Links to repository material open in a browser.

Flutter bundles the Markdown with the app, so the guide and its section links work offline. The screen requires no database changes, migration, or user settings. If the asset fails to load, the screen shows a Retry action. If a browser link fails to open, the screen shows a message.

## Acceptance checks

- Open the guide from Settings and see the rendered contents.
- Select a section from the contents, follow a link to another section, and go back to Settings.
- Verify the bundled guide loads without a network connection and at a narrow width.

## Verification

All 50 Flutter tests passed. The guide widget test opened the bundled document from Settings at a width of 360 logical pixels, followed a contents link, and returned to Settings. Browser launching has yet to be verified on a device.

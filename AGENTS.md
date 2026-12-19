# My Budgeter repository instructions

## Documentation and feature specifications

For every change, update the relevant documentation and feature specifications in the same change. This applies to new features, fixes, UI and wording changes, data changes, and release or workflow changes. Check the bundled functional guide, README, roadmap, and affected files in `docs/features/` for instructions, examples, or verification notes that need updating.

Update the existing specs for affected features. For a new feature, write a Markdown spec in `docs/features/<feature-name>.md` before changing implementation code. A roadmap entry can define the order of work, but the feature spec is where the behavior and acceptance criteria are recorded.

Each spec should cover:

- The user problem and intended outcome.
- Scope, including behavior that belongs to a later feature.
- The main user flows, entry points, and relevant empty, error, and edge states.
- Data and migration changes, including how the feature handles existing records. Describe offline behavior and any server or sync dependencies when applicable.
- Acceptance criteria and how to verify them.

Before handing off, confirm the docs and specs describe the implemented behavior. Record what was verified and any known limits. Include the documentation with the implementation in the same pull request. When the feature comes from [ROADMAP.md](ROADMAP.md), link its spec from the corresponding entry.

## Building the iOS app

Use the release workflow in [docs/features/ios-release.md](docs/features/ios-release.md) when archiving or exporting iOS builds. Keep `PRODUCT_BUNDLE_IDENTIFIER` scoped to the Runner target in Xcode project settings. Do not pass it as a global `xcodebuild` command-line setting, because that overrides bundle IDs on embedded plugin bundles and creates duplicate identifiers that App Store validation rejects. For App Logger builds, map the local `.env` `apploggerkey` value to the Dart define `APP_LOGGER_API_KEY` through a temporary, untracked defines file. Never print or commit the key or the generated defines file.

# iOS release

Prepare My Budgeter for App Store Connect or TestFlight using the existing bundle identifier `com.sakayta.mybudget`. The release version is `1.0.5`, build `5`, from `pubspec.yaml`. Keep the iOS deployment target at 15.0. Use Xcode 26 or later with the iOS 26 SDK or later. [Apple SDK requirements](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)

The app’s display name is **My Budgeter**. Existing installations and backups continue to use their existing identifiers. Set the matching App Store name in App Store Connect when preparing the listing.

## Build and verify

1. Run `flutter test --no-pub` after resolving dependencies.
2. Run `flutter build ipa --release --no-codesign` to produce a local archive when distribution signing is unavailable. Inspect the archive in `build/ios/archive/` for the version, build number, bundle identifier, and bundled privacy manifests.
3. For a signed App Store export, select the team that owns the bundle identifier for the Runner target in `ios/Runner.xcworkspace`. Confirm that App Store signing is available and that the build number is available for the release in App Store Connect. Run `flutter build ipa --release`, or archive and export using Xcode Organizer. Validate the signed build before upload. [Flutter iOS release guide](https://docs.flutter.dev/deployment/ios)
4. On an iPhone running the signed build, check a fresh install and an update with existing budget data. Verify account tabs and rollover, transaction entry, bill payment, local notifications, and App Lock if enabled.
5. Confirm the App Store Connect privacy disclosures and release metadata match the build. Remote logging is optional and is enabled only when a logging key is provided at build time. The default release command leaves remote logging disabled.

## Release notes

- Organize budgets into Regular, Occasional, and Inactive tabs. Occasional balances carry forward across cycles.
- Find transactions with a consolidated filter sheet and open Reports or CSV export through More transaction actions.
- Search for a budget when setting up a bill. Upcoming and Overdue cards show highlighted due-date labels and compact payment and installment buttons.

## Verification for 1.0.5 build 5

All 53 Flutter tests passed. The unsigned Xcode archive built with the iOS 26 SDK, passed Flutter’s app settings validation, and contained 16 readable privacy manifests. Its display name is **My Budgeter**. App Store signing, upload validation, and signed-device testing are pending. The build Mac has a development identity and needs access to distribution signing for this bundle identifier.

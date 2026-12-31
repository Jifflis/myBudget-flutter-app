# iOS release

Prepare My Budgeter for App Store Connect or TestFlight using the existing bundle identifier `com.sakayta.mybudget`. The release version is `1.0.6`, build `8`, from `pubspec.yaml`. Keep the iOS deployment target at 15.0. Use Xcode 26 or later with the iOS 26 SDK or later. [Apple SDK requirements](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)

The app’s display name is **My Budgeter**. Existing installations and backups continue to use their existing identifiers. Set the matching App Store name in App Store Connect when preparing the listing.

The iOS `Info.plist` includes photo library, camera, and location purpose strings because the file picker dependency references those protected APIs. Its optional camera can tag captured images with location. Current app flows use the picker for JSON backup restore and CSV/JSON export, so they do not invoke photo or location access.

## Build and verify

1. Resolve dependencies and run `flutter test --no-pub`.
2. To build with remote App Logger delivery, create a temporary Dart defines file from the local `.env` key without printing or committing the key:

   ```sh
   python3 -c 'import json,pathlib; d=json.loads(pathlib.Path(".env").read_text()); pathlib.Path("/tmp/my-budgeter-ios-defines.json").write_text(json.dumps({"APP_LOGGER_API_KEY":d["apploggerkey"]}))'
   flutter build ios --release --no-codesign --dart-define-from-file=/tmp/my-budgeter-ios-defines.json
   rm /tmp/my-budgeter-ios-defines.json
   ```

   Omit the defines file and `--dart-define-from-file` option when remote logging is not wanted. Builds without the define use local diagnostics only.
3. Archive with the Apple Developer team that owns `com.sakayta.mybudget`, allowing Xcode to manage signing:

   ```sh
   xcodebuild -workspace ios/Runner.xcworkspace \
     -scheme Runner -configuration Release -sdk iphoneos \
     -destination 'generic/platform=iOS' \
     -archivePath build/ios/archive/My-Budgeter.xcarchive \
     CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM=42WBSDB2ZP \
     -allowProvisioningUpdates archive
   ```

   Do not pass `PRODUCT_BUNDLE_IDENTIFIER` globally to `xcodebuild`. The Runner target already owns `com.sakayta.mybudget`; a global override also changes embedded plugin bundle identifiers and causes App Store validation to report duplicate IDs.
4. Export an App Store Connect IPA. Automatic signing during export can re-sign a development archive with the team’s Apple Distribution certificate:

   ```sh
   python3 -c 'import plistlib,pathlib; pathlib.Path("/tmp/my-budgeter-export-options.plist").write_bytes(plistlib.dumps({"method":"app-store-connect","signingStyle":"automatic","teamID":"42WBSDB2ZP","stripSwiftSymbols":True,"uploadSymbols":True}))'
   xcodebuild -exportArchive \
     -archivePath build/ios/archive/My-Budgeter.xcarchive \
     -exportPath build/ios/app-store-export \
     -exportOptionsPlist /tmp/my-budgeter-export-options.plist \
     -allowProvisioningUpdates
   rm /tmp/my-budgeter-export-options.plist
   ```

   Validate the exported IPA’s bundle identifiers, signing certificate, and provisioning profile before upload. Uploading is a separate step. [Flutter iOS release guide](https://docs.flutter.dev/deployment/ios)
5. On an iPhone running the signed build, check a fresh install and an update with existing budget data. Verify account tabs and rollover, transaction entry, bill payment, local notifications, App Lock if enabled, and App Logger delivery when the key is configured.
6. Confirm the App Store Connect privacy disclosures and release metadata match the build.

## Release notes for 1.0.6

- Transactions opens on the current budget cycle and can be filtered by Regular or Occasional account type. The filter sheet keeps Reset and Apply visible while scrolling.
- Transaction entry has a larger amount field and collapses optional categories and tags by default.
- New accounts start with Spending alerts off. Accounts with cycle activity keep their position on Home when marked inactive.
- Edit recurring bills from Schedules, or delete a schedule without payment history and recreate it if you entered the wrong frequency or first due date.
- Select a main menu item to close child screens and return to that tab's main screen.

## Verification for 1.0.5 build 7

Build 7 includes photo library, camera, and location purpose strings required by APIs referenced in the iOS file picker dependency. The iOS 26 release archive is built from `develop` with the App Logger key configured. Xcode exports an App Store Connect IPA using automatic signing with the Apple Developer team’s Cloud Managed Distribution certificate and store provisioning profile. Confirm the exported app has bundle ID `com.sakayta.mybudget`, version `1.0.5`, build `7`, all three purpose strings, and the App Logger define before upload. Apple’s iOS 27 SDK requirement begins in April 2027; the current Xcode 26 build may report that future requirement as a warning before then.

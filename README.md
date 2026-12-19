# My Budgeter

My Budgeter is a Flutter app for managing budget accounts, recording income and expenses, tracking recurring bills, and reviewing spending. Budgeting works offline with data stored on the device.

Use **Regular** accounts for expenses you expect most cycles, such as groceries and utilities. Use **Occasional** accounts for one-off or infrequent expenses, such as a trip or a home repair. Home shows separate totals for each group and an **Inactive** tab for past activity.

In version **1.0.5** (build **5**), Occasional balances carry into the next cycle, Transactions has a consolidated filter sheet, and Bills has searchable budget selection and due-date badges.

- [Complete functionality guide](docs/functional-guide.md) covers setup, daily workflows, settings, exports, recovery, and feature limits.
- [Feature specifications](docs/features/) contain implementation details and verification history.
- [Roadmap](ROADMAP.md) tracks planned work.

In the app, open **Settings → My Budgeter guide** to read the guide offline.

## Run locally

With Flutter and your target platform's tooling installed, run these commands from the repository root.

```sh
flutter pub get
flutter run
flutter test
```

Use `flutter devices` to find a target and `flutter run -d <device-id>` to select one. Native integration tests live in [integration_test](integration_test/). For example, run `flutter test integration_test/budget_workflow_test.dart -d macos` on a Mac with the required tooling.

See the [iOS release guide](docs/features/ios-release.md) and [Android internal release guide](docs/features/android-internal-release.md) for platform builds. Optional diagnostic configuration is documented in the [application logging spec](docs/features/application-logging.md).

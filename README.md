# My Budgeter

My Budgeter is a Flutter app for managing budget accounts, recording income and expenses, tracking recurring bills, and reviewing spending. Budgeting works offline with data stored on the device.

Use **Regular** accounts for expenses you expect most cycles, such as groceries and utilities. Use **Occasional** accounts for one-off or infrequent expenses, such as a trip or a home repair. Home shows separate totals for each group. Accounts made inactive keep their place if they have transactions in the selected cycle and move to **Inactive** if they have none.

Version **1.0.6** (build **8**) opens Transactions on the current cycle and adds filters for Regular and Occasional accounts. It also simplifies transaction entry and lets you delete recurring schedules with no payment history.

- [Complete functionality guide](docs/functional-guide.md) covers setup, daily workflows, settings, exports, recovery, and feature limits.
- [Promotional video script](docs/promo-budget-account-video.md) gives a video agent the narration and shots for the budget account tutorial.
- [Feature specifications](docs/features/) contain implementation details and verification history.
- [Roadmap](ROADMAP.md) tracks planned work.

To update an existing bill, open **Bills → Schedules** and select **Edit schedule**.
To replace a schedule entered by mistake, use **Delete schedule** under **Schedules** if it has no payment history, then add it again.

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

# Application logging

Record My Budgeter startup, navigation, user operations, and handled and unhandled failures through `simple_app_logger`. Messages use fixed descriptions or app-defined labels. Financial data, input text, credentials, and exception contents are excluded. Only the listed successful operations use the optional SDK action field.

Native builds read `APP_LOGGER_API_KEY` from the top-level JSON entry in the local `.env` file with `flutter run --dart-define-from-file=.env`. Builds without the key use local diagnostics. Logger initialization and write failures must allow budgeting to continue. The SDK queues events locally during offline use and handles delivery when it reconnects. Existing budget data and its schema require no changes.

Verify startup with and without a key, navigate among tabs and screens, exercise saves, deletes, exports and validation failures, and check the project logs for action names on successful operations and empty actions on other messages. Check that backup paths and entered values are absent.

The debug Flutter bundle builds with `.env` supplied, and the bundled assets contain only `environment.json`. All 46 unit and widget tests passed. Delivery to the live App Logger dashboard still needs an on-device check. Web builds use local diagnostics. Keep the key-bearing changes to the tracked `.env` file out of commits.

Screen navigation is logged when the visible page changes on the root navigator or a tab navigator. Transitions identify the source and destination routes, including when a page is replaced or the user goes back. Dialogs and route arguments are excluded.

## Successful action names

Attach an App Logger action only after the corresponding write or export succeeds. The supported names are `add_account`, `add_transaction`, `add_bill`, `export_transaction`, `export_backup`, `restore_backup`, `change_currency`, `save_budget_cycle`, `pause_bill`, `advance_payment`, `update_account`, `update_transaction`, and `enable_applock`. Keep attempt and error messages untagged. Verify that cancellations, failed writes, a repeated bill pause, and a duplicate payment do not emit these success events. Bill edits and app lock updates do not count as new setups. No database or migration changes are required.

For a local macOS run, use `flutter run -d macos --dart-define-from-file=.env`. The debug console reports when the build is missing the key and shows delivery state and queue size without printing credentials. A macOS debug run with the configured local key delivered its four startup and navigation events, returning the queue to zero.

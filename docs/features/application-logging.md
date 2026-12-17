# Application logging

Record My Budget startup, navigation, user operations, and handled and unhandled failures through `simple_app_logger`. Messages use fixed descriptions or app-defined labels. Financial data, input text, credentials, exception contents, and the optional SDK action field are excluded.

Native builds read `APP_LOGGER_API_KEY` from the top-level JSON entry in the local `.env` file with `flutter run --dart-define-from-file=.env`. Builds without the key use local diagnostics. Logger initialization and write failures must allow budgeting to continue. The SDK queues events locally during offline use and handles delivery when it reconnects. Existing budget data and its schema require no changes.

Verify startup with and without a key, navigate among tabs and screens, exercise saves, deletes, exports and validation failures, and check the project logs for messages with empty actions. Check that backup paths and entered values are absent.

The debug Flutter bundle builds with `.env` supplied, and the bundled assets contain only `environment.json`. All 46 unit and widget tests passed. Delivery to the live App Logger dashboard still needs an on-device check. Web builds use local diagnostics. Keep the key-bearing changes to the tracked `.env` file out of commits.

Screen navigation is logged when the visible page changes on the root navigator or a tab navigator. Transitions identify the source and destination routes, including when a page is replaced or the user goes back. Dialogs and route arguments are excluded.

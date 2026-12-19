# Android internal releases

My Budgeter uses the same signed app bundle and Play upload pattern as ID Maker. A push to the `internal` branch, including a pull request merge, runs Flutter tests and builds a signed Android App Bundle for `com.sakayta.mybudget`. A successful build publishes a completed release to the Google Play **Internal testing** track. Release runs are queued so uploads happen one at a time. [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#concurrency), [Google Play upload action](https://github.com/r0adkll/upload-google-play).

## Setup

Create the `internal` branch from the release-ready branch when ready to start distributing builds. Add these Actions secrets in the My Budgeter repository.

| Secret | Value |
| --- | --- |
| `KEYSTORE_BASE64` | Base64 of the Android upload keystore registered for My Budgeter |
| `KEYSTORE_PASSWORD` | Upload keystore password |
| `KEY_ALIAS` | Upload key alias |
| `KEY_PASSWORD` | Upload key password |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Service account JSON with permission to release My Budgeter to testing tracks |

The app must already be configured for uploads in Play Console. The workflow uses the version name from `pubspec.yaml` and adds the workflow run number to the build number. Set the optional Actions variable `ANDROID_VERSION_CODE_BASE` to the highest Android version code already used in Play if it is higher than the build number in `pubspec.yaml`. If builds are also uploaded from another workflow, coordinate their version codes with this one. Re-running the same workflow uses the same version code. If Play already accepted it, check the internal track before retrying. [Flutter Android release documentation](https://docs.flutter.dev/deployment/android), [Play Console version codes](https://support.google.com/googleplay/android-developer/answer/17367361).

The workflow uses the checked-in Flutter configuration and environment asset. It changes no app data. Builds and uploads require GitHub Actions and Google Play.

## Acceptance checks

- Merge into `internal` and confirm Actions passes tests, produces a signed bundle, and lists the build on **Play Console → Testing → Internal testing**.
- Confirm a pull request or a push to another branch does not publish a release.
- Check that the next run has a higher version code and that failed tests or missing signing secrets stop the upload.

Verification: The workflow YAML and pinned uploader inputs were validated. Version calculation, signing setup, and missing-secret handling were exercised locally. A clean checkout passed all 44 Flutter tests and produced a signed bundle with a temporary upload key. The workflow was not run on GitHub or used to publish to Play.

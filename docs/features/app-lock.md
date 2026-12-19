# App lock

## Goal and recovery

Keep budgeting screens private when the app starts or returns after time away. Settings offers an optional six-digit passcode. Enabling the lock involves entering it twice and acknowledging a randomly generated recovery code. Keep the recovery code somewhere separate from this device. A forgotten passcode can be replaced at the lock screen by entering the recovery code and confirming a new passcode. With both codes lost, there is no offline reset that preserves access. A previously exported backup can be restored in a separate fresh installation. The app does not offer an in-app data wipe.

## Behavior

- Lock on every cold launch when enabled. Cover budgeting screens while the app is inactive and lock after the configured time away. Explain that the delay applies when returning after leaving the app, while a full restart always locks. Passcode or enabled biometrics can unlock it. Offer Right away, After 1 minute, and After 5 minutes. New setups default to 5 minutes, and existing setups keep their saved delay.
- Show passcode creation and recovery instructions during setup. When enabled, show the current passcode field and reveal new passcode fields only after choosing Change passcode. Require the current passcode to save changes or remove the lock. Confirm before turning App Lock off. Show and confirm a newly generated recovery code on each new setup. Cancellation leaves the saved configuration intact.
- Offer biometric unlock when enrolled and verified during opt-in. Explain that the passcode still works, and show when biometrics are unavailable on the device. Cancellation or biometric failure leaves the passcode available. Recovery remains available even when biometrics are unavailable.
- After five consecutive failed passcode or recovery attempts, require a wait before another attempt. Persist the wait across restarts. Storage errors keep the app covered and show Retry.

## Data and compatibility

Store salted passcode and recovery verifiers, lock options, and attempt state in OS secure storage. Existing installations start with App Lock off. App Lock works offline on Android, iOS, and macOS. Backup and restore exclude lock settings and credentials. Android system backup and device transfer exclude the secure preferences tied to the original Keystore. The lock controls access through the app interface. It does not encrypt the budget database or exported backups.

## Acceptance checks

- Cancel setup and verify the app remains unlocked. Complete setup and verify cold launch requires authentication.
- Check short and long background intervals, incorrect codes across restarts, biometric cancellation, changing and removing the passcode, and offline recovery using the recovery code. Verify the optional passcode fields appear only when requested and that turning off App Lock requires confirmation.
- Verify exports leave out lock credentials and restoring a backup preserves the destination device's lock settings.

## Verification

The 29 Flutter tests passed, including the lock screen lifecycle, credential change, retry throttling across service restarts, and recovery. A macOS integration test passed against native Keychain with a separate test key. Debug builds passed for Android, the iOS simulator, and macOS. Biometric prompts were not tested on physical hardware.

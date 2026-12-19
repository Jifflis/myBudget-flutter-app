# Optional biometric setup during onboarding

Show **Set up App Lock** during currency onboarding. On supported devices, users can set a passcode even without biometric enrollment. When enrolled biometrics are detected, the row offers both options. It checks availability again when the app resumes. **Continue** completes onboarding without requiring App Lock. Users can enable biometrics later in My Budgeter Settings.

Setup opens the existing App Lock form with biometric unlock selected for new locks when enrolled biometrics are available. The user chooses and confirms a six-digit fallback passcode, verifies with the device prompt, and acknowledges saving the recovery code. Saving returns to onboarding with the selected currency still in place. Back returns to onboarding without saving changes. If authentication fails or is canceled, the user can retry, turn biometrics off to save a passcode-only lock, or go back and continue.

This uses the existing on-device App Lock storage and works offline without a data migration. Existing App Lock credentials remain subject to the normal settings form validation.

Verify that Continue works with or without enrolled biometrics. On a device with enrolled biometrics, confirm that setup preserves the currency selection, that reopening the app offers biometric and passcode unlock, and that backing out before saving leaves the lock unchanged.

Verification: All 34 Flutter tests passed. The onboarding widget test confirms that the App Lock option is visible and opens without enrolled biometrics, and that Continue remains available after backing out. The native biometric prompt was not tested on a physical device.

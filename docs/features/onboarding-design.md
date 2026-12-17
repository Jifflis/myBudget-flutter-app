# Onboarding design

Give new users one focused screen for choosing a currency, optionally setting up App Lock, and continuing to Home. Center the setup form on wider screens and keep the full form scrollable on short screens and at larger text sizes.

Continue saves the selected currency using the existing offline onboarding flow. While saving, disable the currency picker and other actions. If saving fails, show an inline error and let the user try again with the same selection. Offer passcode setup on supported devices and show whether biometric unlock is available. Returning from it preserves the selected currency and shows confirmation when biometric unlock was enabled.

There are no data or migration changes. Verify currency selection, save feedback and retry, access to Continue on short screens, and the optional biometric setup on supported hardware.

Verification: All 34 Flutter tests passed. The new widget test covers scrolling on a short screen, disabled submission while saving, and preserving currency after a save error. The redesigned screen and biometric prompt were not checked on a physical device.

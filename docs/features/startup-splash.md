# Startup launch screen

Use the platform launch screen as the only splash. While Flutter reads App Lock settings and initializes local data, keep a plain white background that matches the native launch background. Then show App Lock if required, onboarding for a new user, or Home for an existing user.

The iOS launch storyboard uses an empty white view. The unused Flutter template launch image is omitted from the asset catalog. Startup works offline and requires no migration.

To verify, cold-launch on Android and iOS with new and existing data, including an existing installation with App Lock enabled. Check that the branded Flutter splash no longer appears and that the expected destination still opens.

Verification: All 33 Flutter tests passed. The startup widget test confirms initialization still starts without the second splash. Cold launches were not tested on a device.

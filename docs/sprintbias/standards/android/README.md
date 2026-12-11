# Android

How a native Kotlin and Jetpack Compose app is structured, built, signed and shipped to Google Play.

Updated: 2026-12-10

## Rules

- Build the UI in Jetpack Compose with Material 3, using the standard Android control for each job (system back, bottom sheets, snackbars, the system photo picker). Why: users get the platform they know while behavior and copy stay shared with other clients.
- Wire dependencies through one manual app container held as an instance field on the Application class. Why: screens, workers and startup code share the same instances with no DI framework to learn or slow the build.
- Give each screen one ViewModel that exposes one StateFlow of UI state with a fixed phase set: Loading, Content, Empty, Error, Unavailable. Why: every screen handles the same states the same way.
- Let a screen read data only through repository interfaces, never the HTTP client. Why: ViewModels test on the plain JVM with fake repositories.
- Key each ViewModel by the signed-in user and tenant. Why: a sign-out or tenant switch builds a fresh ViewModel and never shows the previous tenant's rows.
- Map every failure to fixed user-facing words in one error mapper. Why: exception text is unsafe and inconsistent on screen.
- Show a transient result as a snackbar, a blocking load failure inline with Try again, and a lasting condition as an in-content banner. Why: one placement rule keeps every screen predictable.
- Let the Navigation Compose back stack own system back, and enable a BackHandler only while in-screen state such as an open dialog or unsaved form needs it. Why: an enabled back callback stops the predictive back animation, which is on by default when targeting API 36.
- Declare no orientation lock, resizability or aspect-ratio limit, and keep input through rotation and resizing. Why: Android 16 ignores those limits on screens 600 dp and wider, and the temporary opt-out ends at API 37.
- Draw edge-to-edge, pad content by the safe insets where it sits, and pass Scaffold padding down instead of adding the same inset twice. Why: edge-to-edge is enforced from target SDK 35 with no opt-out at 36, and a doubled inset leaves gaps.
- Use the system camera intent with a FileProvider, the system photo picker and OpenDocument instead of camera or storage permissions. Why: the picker needs no media permission, and fewer dangerous permissions mean less to justify in Play review and the Data safety form.
- Keep every version in the Gradle version catalog, and comment any version held below latest stable with the reason, the date checked and when to drop it. Why: a held version stays a reviewable decision instead of drift.
- Fail the build on any lint error, with dependency checks on. Why: problems surface before review, not in the field.
- Keep debug builds unminified, and turn on R8 minification and resource shrinking for release builds only. Why: development stays fast with readable traces while the store build is small and quick to start.
- Add only the keep rules R8 cannot infer, and prove the minified build with an end-to-end smoke journey. Why: minification bugs appear only in release builds.
- Generate a Baseline Profile from the startup and main journeys and commit it. Why: cold launch runs ahead-of-time compiled code.
- Permit cleartext only in the debug manifest, and ship release with a network security config that allows no cleartext. Why: a release build can only speak HTTPS.
- Make the release build refuse to run without an https API base URL and a signing config. Why: a store build can never carry a dev default or ship unsigned.
- Read signing credentials from a gitignored properties file or the environment, and block apk, aab, keystore and mapping files with gitignore plus a pre-commit hook. Why: signing material and unreviewable binaries stay out of the repository.
- Turn on Play App Signing with an upload key separate from the app signing key, and back up the upload keystore offline in two places. Why: Google holds the app signing key, and a lost upload key blocks releases until a Play Console reset goes through.
- Build a staging variant with initWith(release) and its own applicationId. Why: testers run the exact release configuration beside the store app.
- Upload the R8 mapping taken from the same bundle you upload. Why: crash stacks in the Console stay readable and match the build.
- Release to production as a staged rollout, and require an explicit fraction or full flag to reach users. Why: a bad build reaches a few users first and can be halted.
- Check the merged release manifest's permissions against a committed list and fail on drift. Why: libraries merge permissions that Play review and the Data safety form both see.
- Offer account deletion in the app and at a public web URL, and declare in the Data safety form the deletion link, what deletion removes and what it keeps. Why: Play requires both paths and an accurate declaration.

## Boundary

- Accepts JSON over HTTPS from the API, through one shared OkHttp client with pinned keys.
- Accepts a short-lived access token and a refresh token, stored only in Keystore-encrypted storage on the device.
- Returns user writes as queued records with client-made UUIDs, sent when the network allows.
- Sends a client identity header (platform, version, build, commit) on every request to the API origin and to no other host.
- Honors a minimum-build signal from the server by showing an update screen and holding queued writes.
- Guarantees no cleartext traffic, no tokens in backups, and no data from one tenant on another tenant's screen.

## Dependencies

Need							Choose												Notes
UI								Jetpack Compose with Material 3						Pin through the Compose BOM
Navigation						Navigation Compose									Type-safe routes, one back stack per tab
Screen state					AndroidX Lifecycle ViewModel and SavedStateHandle	Collect with collectAsStateWithLifecycle
Dependency wiring				Manual app container								Constructor wiring in one Application-held container
Local database					Room with KSP and the Room Gradle plugin			Export schemas and test migrations
Token blob and small settings	Jetpack DataStore									Encrypt secrets with an Android Keystore key; security-crypto is deprecated
Background work					WorkManager											Unique periodic work plus expedited one-time work
HTTP							OkHttp 5											One client; pins from the network security config; disk cache
JSON							kotlinx.serialization								Its consumer rules cover R8
Password and passkey sign-in	Jetpack Credential Manager							Needs Digital Asset Links on your domain
App lock						AndroidX Biometric									BiometricPrompt with device credential
Splash							AndroidX core-splashscreen							Backports the API 31 splash to older devices
Startup speed					Baseline Profile plugin and AndroidX Benchmark		Regenerate when the startup path changes
Web links						AndroidX Browser Custom Tabs						Fall back to a plain view intent
Forced updates					Play In-App Updates									Talks only to the Play Store app
Photo metadata					AndroidX ExifInterface								No Play Services needed
JVM tests						JUnit and Robolectric								ViewModel tests need neither device nor Robolectric
Device tests					UI Automator										One smoke journey on an emulator

## Sources

- https://developer.android.com/guide/navigation/custom-back/predictive-back-gesture — checked 2026-12-10
- https://developer.android.com/about/versions/16/behavior-changes-16 — checked 2026-12-10
- https://developer.android.com/develop/ui/compose/layouts/insets — checked 2026-12-10
- https://developer.android.com/training/data-storage/shared/photopicker — checked 2026-12-10
- https://developer.android.com/privacy-and-security/security-config — checked 2026-12-10
- https://developer.android.com/studio/publish/app-signing — checked 2026-12-10
- https://developer.android.com/jetpack/androidx/releases/security — checked 2026-12-10
- https://support.google.com/googleplay/android-developer/answer/13327111 — checked 2026-12-10
- https://support.google.com/googleplay/android-developer/answer/10787469 — checked 2026-12-10
- https://developer.android.com/topic/architecture — cited 2026-12-10
- https://developer.android.com/build/shrink-code — cited 2026-12-10
- https://developer.android.com/topic/performance/baselineprofiles/overview — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

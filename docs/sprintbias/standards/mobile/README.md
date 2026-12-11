# Mobile

Rules both native apps share: platform parity, screen behavior, session handling on the device, offline presentation and photos.

Updated: 2026-12-10

## Rules

- Build one native app per platform, SwiftUI on iOS and Kotlin with Jetpack Compose on Android, over one versioned API. Why: Each app feels native while the server holds one contract.
- Let one platform lead and write its behavior per screen in one spec that the other app matches. Why: Two apps built from one spec drift less than two apps built from each other.
- Match the spec's behavior, data, gating, states and copy meaning on the second platform, and draw it with that platform's own controls, icons and navigation. Why: Users get familiar controls without a second product.
- Record each deliberate presentation difference beside the spec. Why: A reviewer can tell an intended difference from drift.
- Start any change to what a screen sends, gates or means in the shared spec, never as a one-platform presentation choice. Why: Behavior changes reach both apps together.
- Keep event names, error codes, enum wire values and stored-data formats identical in both apps, held by a parity test. Why: One query or one fix covers both platforms.
- Mirror the web app's sections, labels, field names and design tokens on each screen, and add only what a phone needs: camera, offline queue, biometrics, tab bar. Why: Users and support see one product.
- Keep brand values in one native theme file per app, derived from the web tokens, and read every color and font from it. Why: The brand changes in one place and never forks.
- Hide a control the user's permissions do not allow, and gate it on the permission its endpoint checks. Why: Greyed controls invite taps that fail, and a matching gate never offers a refused write.
- Read the permission set per user and tenant from the server, save it for offline use, and treat it as display only. Why: The server stays the real gate, and screens still draw offline.
- Let online and offline follow the device's network path, with no in-app switch. Why: A manual mode gets left in the wrong state.
- Show one shared needs-a-connection state on screens that read the server live, and keep store-backed screens working the same offline. Why: Stale data never poses as live, and no spinner waits forever.
- Map every failure to fixed user words by status and error code in one mapper. Why: Users never see raw exception or library text, and both apps say the same thing.
- Show a finished result briefly, a blocking load failure inline with Try again, and a lasting condition as a banner that stays until it clears. Why: Each kind of message has one predictable place.
- Confirm an irreversible action in a system dialog: a question naming the action, one line on what is lost, and a destructive button that repeats the action. Why: People see the cost before they pay it.
- Ask before discarding a form with unsaved input, and close a clean form at once. Why: Work is never lost to a stray swipe.
- Share one in-flight token refresh across concurrent 401s, and retry each request once after it. Why: Parallel refreshes tear a rotating refresh family.
- Land a fresh sign-in unlocked, lock the UI on a cold launch with a restored session and after an idle period, and open it when the device has no passcode. Why: The sign-in already proved identity, and a phone with no lock is never bricked.
- Wipe the tokens on the device first at sign-out, then revoke on the server without waiting on the result. Why: Sign-out works offline, and the server session still ends.
- Pick the active tenant from a saved choice still on the user's list or the server's resolved default, and ask only when several remain. Why: The app never guesses the first tenant.
- Rebuild the whole signed-in shell on every tenant switch, user change and sign-out. Why: No screen keeps the previous tenant's data.
- Resize a photo before saving it, about 2048 px on the long edge and JPEG near 500 KB, and strip its metadata to the capture time, keeping location only when the feature needs it and the user has agreed. Why: Uploads stay small on weak signal, and both stores allow only the data a feature needs, with location used only after consent.
- Pick library photos through the system photo picker, and ask for camera and location access in context the first time they are needed, with a purpose string that says why. Why: The picker needs no library permission, and a denied prompt still lets the photo attach.
- Keep touch targets at least 44x44 pt on iOS and 48x48 dp on Android, and check key screens at the largest text size. Why: Apple and Android set these minimums so every control stays easy to hit and read.
- Compile unfinished features out of the store build with per-build flags. Why: Code ships on schedule, and App Review rejects hidden or dormant features in a submitted build.

## Boundary

- Accepts from the API: one versioned contract, errors as RFC 9457 Problem Details with a machine-readable code, the tenant-scoped permission set and the minimum supported build.
- Accepts from the auth layer: a token pair and device-bound proof keys, stored as the native tokens standard sets out.
- Sends to the API: the access token with its proof, the active tenant per request, a client identity header and device-minted UUIDs.
- Hands to the sync layer: additive captures with their owner, and reads cached lists and queue state from it.
- Guarantees: credentials never leave the device, diagnostics carry no personal data, and both apps behave the same for the same input.

## Dependencies

Need				Choose														Notes
iOS UI				SwiftUI														iOS 17 or later; details in the ios layer
Android UI			Kotlin, Jetpack Compose, Material 3							Details in the android layer
Credential storage	iOS Keychain; Android Keystore-wrapped store				Readable after first unlock, this device only, no backup
Device proof key	Secure Enclave P-256; Android Keystore EC P-256				Hardware-backed; StrongBox only when the threat model needs it; no user presence required
App lock			LocalAuthentication; BiometricPrompt with device credential	Gates the UI only, never the credential
Passkeys			AuthenticationServices; Credential Manager					Keep a password path for bootstrap and recovery
Photo picking		PhotosPicker or PHPicker; Android photo picker				No photo library permission needed
Icons				SF Symbols; Material Symbols								One platform set per app, never the web icon set
HTTP				URLSession; OkHttp											One long-lived client per app for connection reuse

## Sources

- https://developer.apple.com/app-store/review/guidelines/ — checked 2026-12-10
- https://developer.apple.com/app-store/app-privacy-details/ — checked 2026-12-10
- https://developer.apple.com/design/human-interface-guidelines/buttons — checked 2026-12-10
- https://developer.android.com/guide/topics/ui/accessibility/apps — checked 2026-12-10
- https://developer.android.com/training/data-storage/shared/photopicker — checked 2026-12-10
- https://developer.android.com/privacy-and-security/keystore — checked 2026-12-10
- https://mas.owasp.org/MASVS/ — cited 2026-12-10
- https://developer.apple.com/documentation/photokit/phpickerviewcontroller — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

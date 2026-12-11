# iOS

How a Swift and SwiftUI app is structured, configured, built and submitted to the App Store.

Updated: 2026-12-10

## Rules

- Build the UI in SwiftUI with an iOS 17 or later deployment target and the Swift 6 language mode. Why: Strict concurrency checking finds data races at compile time.
- Generate the Xcode project from a committed XcodeGen manifest and keep the .xcodeproj out of git. Why: Configs, schemes and settings stay reviewable text with no project-file merge conflicts.
- Pin each Swift package to an exact version, commit Package.resolved, and bump a package on purpose after reading its release notes. Why: A fresh clone or the archive machine never pulls an unreviewed release into a store build.
- Give each environment its own build configuration, and feed API host, feature flags and any NSPinnedDomains entries from build settings through Info.plist into one Config type. Why: Nothing environment-specific is hardcoded in source.
- Ship the staging build as a separate app with its own bundle id and Keychain access group. Why: Staging and production install side by side and never share tokens.
- Bump the build number once per store upload and commit the change. Why: Each upload is unique and traceable to source.
- Stamp the short commit hash into the built Info.plist with a post-build script, and record uncommitted changes in a separate flag. Why: Every request and report names the exact source it came from.
- Keep App Transport Security at its defaults in the release build, and allow NSAllowsLocalNetworking only in local development configurations. Why: The store build speaks TLS 1.2 or later to every host.
- Let one root view choose the screen in a fixed order: update required, app lock, tenant picker, signed-in shell. Why: One place decides what shows, so no two gates fight.
- Give the signed-in shell an identity keyed on the active tenant id. Why: SwiftUI rebuilds every tab on a switch, and no view keeps stale state.
- Give each tab its own NavigationStack. Why: Switching tabs keeps each tab's place.
- Pass the session permission set through the SwiftUI environment. Why: Any view gates a control without threading the set by hand.
- Keep design tokens in one Theme file and draw icons with SF Symbols. Why: Views carry no raw colors, and icons match the system and Dynamic Type.
- Start the biometric unlock from one view, make the unlock single-flight, and let other code only set the locked flag. Why: Two concurrent evaluatePolicy calls cancel the first, often with no prompt shown.
- Use the deviceOwnerAuthentication policy and retry a system or app cancel quietly a few times. Why: The passcode backs up biometrics, and a launch transition does not strand the user on a lock screen.
- Keep one URLSession alive for API calls across sync triggers. Why: A new TLS connection costs extra round trips on every check.
- Set ITSAppUsesNonExemptEncryption to false when the app uses only encryption built into the OS, such as HTTPS, the Keychain and CryptoKit, and revisit it when adding any other encryption. Why: OS-provided encryption is exempt, and the key answers the export questions on every upload.
- Ship a PrivacyInfo.xcprivacy that declares collected data and every required-reason API with its approved reason, include each SDK's own manifest, and validate the archive before upload. Why: App Store Connect rejects invalid manifests and flags undeclared required-reason APIs.
- Serve the apple-app-site-association file from the passkey relying-party host and list every app id that signs in with passkeys. Why: Passkeys bind to the app only through that file, and devices read it through Apple's CDN, so a change reaches them only after the CDN refreshes.
- Offer Sign in with Apple or another privacy-focused login only when a third-party or social login sets up the primary account. Why: Guideline 4.8 asks for the equivalent option only beside third-party logins, and exempts apps that use only their own or an existing business account.
- Spend store keywords only on words absent from the app name, subtitle and category, with no plurals of words already used. Why: Apple counts those as duplicates, and the field holds only 100 characters.
- Enter the review sign-in again on the App Store version page after TestFlight review. Why: TestFlight test information does not carry over.
- Ask for unlisted distribution for an app meant for employees, partners or other known audiences. Why: The app still passes App Review and installs by direct link, outside search and charts.

## Boundary

- Accepts from the mobile layer: the shared behavior spec, copy, error mapping and diagnostics vocabulary.
- Accepts from the build: one configuration per environment with API host, flags, pins, version and build number.
- Returns to the API: requests that carry the client identity header, the active tenant and a device-bound proof.
- Guarantees on the device: tokens in the Keychain only, local stores under Application Support, and the UI gated by the app lock.

## Dependencies

Need			Choose							Notes
UI				SwiftUI							iOS 17 or later; UIKit only where SwiftUI has no API
Project file	XcodeGen						The committed manifest is the source of truth
Local database	GRDB over SQLite				Exact version pin; see keychain-and-local-storage.md
HTTP			URLSession						One long-lived session; NSPinnedDomains for any pins
Crypto			CryptoKit and Secure Enclave	Proof signing and file hashes
Credentials		Keychain Services				Generic password items, after first unlock, this device only
App lock		LocalAuthentication				deviceOwnerAuthentication policy
Background work	BackgroundTasks					App refresh and processing tasks
Connectivity	Network framework NWPathMonitor	Drives online and offline
Passkeys		AuthenticationServices			Platform public-key credential provider
Logging			OSLog							Fallback diagnostics sink

## Sources

- https://developer.apple.com/documentation/security/preventing-insecure-network-connections — checked 2026-12-10
- https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations — checked 2026-12-10
- https://developer.apple.com/documentation/bundleresources/privacy-manifest-files — checked 2026-12-10
- https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk — checked 2026-12-10
- https://developer.apple.com/documentation/xcode/supporting-associated-domains — checked 2026-12-10
- https://developer.apple.com/documentation/localauthentication/lapolicy/deviceownerauthentication — checked 2026-12-10
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nspinneddomains — checked 2026-12-10
- https://developer.apple.com/app-store/review/guidelines/ — checked 2026-12-10
- https://developer.apple.com/app-store/search/ — checked 2026-12-10
- https://developer.apple.com/support/unlisted-app-distribution/ — checked 2026-12-10
- https://developer.apple.com/documentation/swiftui — cited 2026-12-10
- https://www.swift.org/documentation/concurrency/ — cited 2026-12-10
- https://github.com/yonaskolb/XcodeGen — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

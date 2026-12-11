# Mobile Release and Diagnostics

Certificate pinning, field diagnostics, store privacy answers and in-app account deletion for both native apps.

Updated: 2026-12-10

## Rules

- Pin only when the threat model calls for it, one team runs both the app and the API host, and the server can force an app update; otherwise rely on system trust and Certificate Transparency. Why: OWASP and Apple both find that pinning usually costs more in outages than it adds, and a pin set needs a sure way to change.
- Pin the SHA-256 hash of each key's SubjectPublicKeyInfo, never the whole certificate. Why: A certificate reissued on the same key needs no app update.
- Pin the issuing CA keys every chain the server can present, cross-signs and the RSA and ECDSA siblings included, when the leaf renews every few months, and pin a leaf key only when it stays fixed. Why: Apple recommends CA keys so a renewed leaf needs no app update, and a leaf pin breaks on every key change.
- Ship at least two pins, the current key and a backup, and ship the next key before the server ever presents it. Why: An installed app learns new pins only from a new build.
- Rotate the server onto the backup key only after one release cycle plus the longest offline gap, such as the refresh token lifetime. Why: A device offline for weeks still connects after the rotation.
- Declare pins in the platform's own config, NSPinnedDomains on iOS and the network security config pin-set on Android, fed per environment as base64 SHA-256 SPKI strings. Why: OWASP prefers declarative platform pinning to hand-written trust code, and both formats take the same captured value.
- Pin only the API host, on top of normal system trust, and leave storage, CDN and telemetry hosts on system trust. Why: Pinning adds protection where it matters without breaking third-party hosts.
- Fail a pin miss closed to one recognizable error with no option to proceed, and report it once per process. Why: Users see a plain connection line, and the team sees a possible interception or a missed rotation.
- Check the served chain after every certificate renewal, on the oldest supported OS, and rerun a pinning test against a local TLS server after each HTTP library upgrade. Why: Older devices anchor at older roots, and a library change can move where a pin failure surfaces.
- Set the Android pin-set expiration past the support life of the oldest build, and treat a build with an empty pin set as the emergency kill switch, with the backup pin as the real safety net. Why: An expired pin set stops pinning on stale installs, while the kill switch still needs a release.
- Give each app one diagnostics reporter, with event names, field keys and enum values shared across platforms and held by a parity test. Why: One query finds a failure on either platform.
- Type every diagnostics field as a flag, count, duration, closed enum, error type name or validated UUID, with no free-text variant. Why: An email, token or URL cannot be expressed, so it cannot leak.
- Send one random per-install id as the only device identifier. Why: Reports correlate without naming a person, device or tenant.
- Queue events on disk with a fixed cap that drops the oldest, and flush after each report and on reconnect, one flush at a time. Why: Field failures survive no signal and relaunches without filling the phone.
- Keep the reporter apart from the sink, and fall back to the OS log when no telemetry URL is set. Why: A new backend plugs in with no change at call sites.
- Let the server switch diagnostics off through the signed-in profile, and keep the build flag only for builds with no sink. Why: Telemetry stops in minutes with no app release.
- Declare every data type the app sends off the device and keeps beyond serving the request, including content users enter for their employer and the server-assigned user id. Why: Apple and Google both define collection as data leaving the device, whoever owns it.
- Keep the store privacy answers, the privacy manifest or Data safety form, and the public privacy policy in step, and change the written record first. Why: Both stores require the declarations to stay accurate, and a mismatch is a common rejection.
- Let users start account deletion from account settings inside the app, and also from a public web page that needs no app install. Why: Apple requires the in-app start, and Google Play requires both paths.
- Show a confirmation that says what is deleted, what is kept and why, how long deletion takes, and how many unsent local records will never be sent. Why: Users decide with the full cost in view.
- On confirm, revoke every session and refresh family and delete the password, second factors and passkeys at once, then delete the account and its personal data within the stated time. Why: Access ends the moment the user asks, and Apple rejects a deactivate-only path.
- Keep only records the law requires after a deletion, such as a tenant's business and tax records with the user's name as attribution, and disclose that retention and the backup window in the app and the privacy policy. Why: Both stores allow retained data only for stated legal or security reasons that users are told about.
- Show a one-time notice on the sign-in screen after a deletion completes. Why: Apple asks apps to confirm when deletion is done.
- Give store review a working demo account on production with synthetic data and no second factor, kept out of the repository, and test it on submission day. Why: App Review requires a working demo account or demo mode, and a failed sign-in stops the review.
- List only shipped features in store text and review notes, and match them to what the store build shows. Why: Store metadata must reflect the app's real experience, and flagged-off features read as false claims.

## Sources

- https://cheatsheetseries.owasp.org/cheatsheets/Pinning_Cheat_Sheet.html — checked 2026-12-10
- https://community.owasp.org/controls/Certificate_and_Public_Key_Pinning — checked 2026-12-10
- https://raw.githubusercontent.com/OWASP/mastg/master/knowledge/android/MASVS-NETWORK/MASTG-KNOW-0015.md — checked 2026-12-10
- https://developer.apple.com/news/?id=g9ejcf8y — checked 2026-12-10
- https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nspinneddomains — checked 2026-12-10
- https://developer.android.com/privacy-and-security/security-config — checked 2026-12-10
- https://developer.apple.com/app-store/review/guidelines/ — checked 2026-12-10
- https://developer.apple.com/support/offering-account-deletion-in-your-app/ — checked 2026-12-10
- https://developer.apple.com/app-store/app-privacy-details/ — checked 2026-12-10
- https://support.google.com/googleplay/android-developer/answer/13327111 — checked 2026-12-10
- https://support.google.com/googleplay/android-developer/answer/10787469 — checked 2026-12-10
- https://mas.owasp.org/MASVS/controls/MASVS-NETWORK-2/ — cited 2026-12-10
- https://letsencrypt.org/certificates/ — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

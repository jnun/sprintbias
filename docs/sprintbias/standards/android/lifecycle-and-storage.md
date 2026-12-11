# Android Lifecycle and Storage

How an Android app survives process death, stores secrets and data on the device, and syncs in the background.

Updated: 2026-12-10

## Rules

- Put process-wide wiring in Application.onCreate and keep it in memory only, with no network call and no database open. Why: a WorkManager wake starts the process with no activity, and a slow onCreate delays every launch.
- Hold the splash screen only until the local session restore finishes, never on a network call. Why: launch stays fast offline.
- Turn on StrictMode thread and VM policies with log penalties in debug builds only. Why: main-thread disk or network work and leaked closeables show in Logcat without crashing anyone.
- Keep a form's typed values, picked ids and local file paths as one serializable draft in SavedStateHandle, written on every change. Why: the form survives rotation and process death while secrets and image bytes stay out of the size-limited saved state.
- Hold text field values as Compose state in the ViewModel. Why: an async StateFlow round trip can drop keystrokes.
- Run saves on viewModelScope, and delete files the form still owns in onCleared. Why: rotation never cancels a save, and an abandoned form leaves no orphan files.
- Store the token pair as one blob in its own DataStore file, encrypted with AES-GCM under a hardware-backed Android Keystore key, and add StrongBox only when the threat model needs it. Why: the key never leaves secure hardware, Jetpack security-crypto and EncryptedSharedPreferences are deprecated in favor of the Keystore, and StrongBox is slower and rarely needed.
- Generate credential keys without user-authentication or unlocked-device requirements, and gate the app screen with a biometric lock. Why: background sync can read tokens on a locked phone while every screen still needs an unlock.
- Prompt with BIOMETRIC_STRONG or DEVICE_CREDENTIAL on API 30 and later, and BIOMETRIC_WEAK or DEVICE_CREDENTIAL on API 29 and lower. Why: API 29 and lower reject BIOMETRIC_STRONG combined with DEVICE_CREDENTIAL.
- Change a Keystore key's properties by generating a new key under a new alias and deleting the old alias at startup. Why: a key's authorizations cannot change after it is created.
- Treat an unreadable token store as locked, and clear the session only on a terminal answer from the server. Why: before the first unlock after boot the store cannot be read, and a wipe then signs the user out for nothing.
- Exclude tokens from cloud backup and device transfer with allowBackup off plus data extraction rules for API 31 and later and full backup rules for older versions. Why: a restored token on another device is a stolen session, and some devices still run device transfer when allowBackup is off.
- Use Room for structured local data, with exportSchema on and each version's schema JSON committed in the same change that raises the version. Why: migrations are tested against the exact schema they produce.
- Test every migration and the full chain from version 1 with MigrationTestHelper, and add the schema folder only to test assets. Why: a wrong migration crashes the app on update, and release builds carry no test files.
- Open databases that hold unsent user data with write-ahead logging, explicit migrations and no destructive fallback. Why: a failed migration must never delete work the user has not synced.
- Run a quick integrity check when a database opens, and rebuild a damaged cache file from the server. Why: damage surfaces at start instead of at the first save, and a cache is safe to refetch.
- Give each user and tenant pair its own cache database file, and replace a cached list in one transaction. Why: tenants never mix, and readers never see half a list.
- Copy every picked or captured file into an app-owned folder under filesDir at pick time, and delete it after the server confirms or the user discards it. Why: content URIs expire, so a queued upload must own its file.
- Schedule background sync as unique periodic work with KEEP plus unique one-time work on demand, both requiring a connected network. Why: repeated triggers coalesce into one run, and work survives process death.
- Mark the one-time work expedited only on API 31 and later, with RUN_AS_NON_EXPEDITED_WORK_REQUEST as the out-of-quota policy. Why: older versions may run expedited work as a foreground service with a notification, and a spent quota still runs the work normally.
- Implement getForegroundInfo in every expedited worker, returning a notification without throwing, on a low-importance channel created only when the notification is built. Why: WorkManager crashes expedited work on older versions without it, and a stray foreground run stays silent.
- Bind the saved user and tenant inside the worker before it syncs. Why: a background wake has no UI state to read them from.
- Run one sign-out routine for every sign-out path: wipe tokens first, cancel WorkManager work, clear the HTTP cache and tenant state, then delete cached lists. Why: no path leaves a worker or cache acting for the old session.
- Share one OkHttp client, and add identity headers through a network interceptor that matches the API origin only. Why: every hop to the API carries them, and storage or telemetry hosts never do.
- Declare any pins in a per-variant network security config pin-set with a backup pin, and prove with a pinning test that the shared OkHttp client enforces it. Why: OWASP and Android name the network security config as the preferred pinning path, and each environment pins its own host.

## Sources

- https://developer.android.com/topic/libraries/architecture/viewmodel/viewmodel-savedstate — checked 2026-12-10
- https://developer.android.com/topic/libraries/architecture/datastore — checked 2026-12-10
- https://developer.android.com/jetpack/androidx/releases/security — checked 2026-12-10
- https://developer.android.com/privacy-and-security/keystore — checked 2026-12-10
- https://developer.android.com/identity/sign-in/biometric-auth — checked 2026-12-10
- https://developer.android.com/identity/data/autobackup — checked 2026-12-10
- https://developer.android.com/training/data-storage/room/migrating-db-versions — checked 2026-12-10
- https://developer.android.com/develop/background-work/background-tasks/persistent/getting-started/define-work — checked 2026-12-10
- https://developer.android.com/training/data-storage/shared/photopicker — checked 2026-12-10
- https://developer.android.com/privacy-and-security/security-config — checked 2026-12-10
- https://raw.githubusercontent.com/OWASP/mastg/master/knowledge/android/MASVS-NETWORK/MASTG-KNOW-0015.md — checked 2026-12-10
- https://www.sqlite.org/pragma.html#pragma_quick_check — checked 2026-12-10
- https://mas.owasp.org/MASVS/ — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

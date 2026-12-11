# iOS Keychain and Local Storage

How an iOS app keeps credentials, local databases and files on the device, and runs network and background work against them.

Updated: 2026-12-10

## Rules

- Store the access token, refresh token and user id as one Codable Keychain item. Why: The pair and its owner are written and read together, never half updated.
- Save credential items with kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly and no user-presence access control. Why: Apple recommends this class for items background work reads, it never migrates to another device, and no token read shows a Face ID prompt.
- Rely on the default access group from the keychain-access-groups entitlement, and expect error -34018 when that entitlement is missing. Why: Staging and production apps stay apart, and a missing entitlement is diagnosed fast.
- Read the session as present, locked or absent, and treat only errSecItemNotFound as absent. Why: A reboot or Keychain glitch never wipes a live session.
- Version Keychain account names, and delete retired items at every launch instead of migrating them. Why: A changed protection policy takes effect cleanly with one fresh sign-in.
- Delete every app Keychain item on the first launch of a fresh install, then write an install marker to UserDefaults. Why: Keychain items outlive an app delete, and a reinstall must never reopen the previous user's session.
- Run that fresh-install wipe only when no file or setting shows an earlier run and the Keychain is readable. Why: An app update or a pre-unlock launch never signs anyone out.
- Keep UserDefaults for small values only: ids, flags, markers and display labels. Why: UserDefaults is unencrypted, backed up and loaded whole at launch.
- Keep every local store under Application Support in an app folder, each in its own SQLite file with its own recovery rule, and mark rebuildable cache files isExcludedFromBackup. Why: Data stays out of the user's Documents, one damaged store cannot take down another, and backups carry only what cannot be refetched.
- Open each SQLite file through one GRDB DatabaseQueue with one migrator, and add each schema change as a new migration after the shipped ones. Why: A phone updating from any public build reaches the same schema.
- Name a cached-data file by the user and tenant UUIDs only, one file per pair, and delete it on sign-out and when the user leaves the tenant. Why: No name or email lands in a path, and nothing outlives the access that fetched it.
- Run PRAGMA quick_check when opening a cache file, and delete and refetch it on failure, with an in-memory store as the last fallback. Why: A cache can always be rebuilt, so the app keeps running.
- Write queue files that hold the user's only copy of work in WAL mode with synchronous FULL. Why: SQLite makes a WAL commit durable across power loss only at FULL, so a saved record survives a crash.
- On damage to a queue file, move it to a quarantine folder and copy its readable rows into a fresh file, never recreating it empty. Why: The queue may hold the only copy of someone's work.
- Run a queue in memory and show a lasting banner when the device itself fails, such as a full disk, instead of quarantining the file. Why: A device error is not damage, and the file stays intact for the next launch.
- Give queue files and their folder the completeUntilFirstUserAuthentication protection class, and use complete for files no background work reads. Why: Background sends run on a locked phone after its first unlock, and everything else gets the strongest class.
- Replace a cached list in one transaction, and apply each batch of queue outcomes in one transaction. Why: Readers see the whole old or whole new state, and observers re-render once per batch.
- Carry the session generation on every store handle, refuse writes through a stale handle, and close a database before deleting its file. Why: A late write never recreates a file that sign-out deleted.
- Parse, hash and write large lists off the main thread. Why: The UI stays responsive during a sync.
- Store attachment files with a path relative to the app folder and their SHA-256, and check the hash before upload. Why: The container path can move between launches, and a changed file fails visibly.
- Copy a file from the Files picker into the app folder at pick time under security-scoped access. Why: The original can move or lose access before the upload.
- Keep an attachment file while any queued row names it, and delete it after a confirmed upload or an explicit discard. Why: No file is orphaned and none disappears under pending work.
- Wrap a send that starts at save time in beginBackgroundTask, called before the send begins and ended exactly once, and hand large file uploads to a background URLSession. Why: A save followed by locking the phone still gets time to send, and the system finishes long transfers itself.
- Schedule a BGAppRefreshTask on every backgrounding and a network-requiring BGProcessingTask only while work waits, and treat earliestBeginDate as a floor the system may run well after. Why: Pending work gets wake-ups without wasting the system's budget, and the system alone picks the launch time.
- Watch connectivity with NWPathMonitor, treat its first report as the starting state, and drop a second reconnect edge within a minute. Why: Launch never counts as a reconnect, and one network change starts one send.

## Sources

- https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlockthisdeviceonly — checked 2026-12-10
- https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication — checked 2026-12-10
- https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup — checked 2026-12-10
- https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app — checked 2026-12-10
- https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate — checked 2026-12-10
- https://developer.apple.com/documentation/uikit/uiapplication/beginbackgroundtask(withname:expirationhandler:) — checked 2026-12-10
- https://developer.apple.com/documentation/network/nwpathmonitor — checked 2026-12-10
- https://www.sqlite.org/pragma.html#pragma_synchronous — checked 2026-12-10
- https://www.sqlite.org/pragma.html#pragma_quick_check — checked 2026-12-10
- https://developer.apple.com/documentation/security/keychain-services — cited 2026-12-10
- https://github.com/groue/GRDB.swift — cited 2026-12-10
- https://www.sqlite.org/wal.html — cited 2026-12-10
- https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-1/ — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

# Conflicts and Status

How sync settles conflicts, detects online and offline, shows its state to the user, and uploads files.

Updated: 2026-12-10

## Rules

- Land every additive record, and flag a doubtful value for review in place of rejecting it. Why: Offline records arrive late by nature, and a field worker's capture is never lost.
- Let a plausibility check warn on the device and flag on the server, and never block Save. Why: The server is the authority, and the device's reference value may be stale.
- Check an ordered value, such as a counter, against its neighbors by event day, not against the current maximum. Why: A late entry for an earlier day is not a conflict.
- Keep a derived current value behind one writer that rebuilds it from the append-only log. Why: It can always be rebuilt after a review changes history.
- Send an offline state change as a command with its own idempotency key and the row version the user saw. Why: The server can tell a stale command from a fresh one.
- Lock the row, compare the version, then apply or reject the command as a version conflict into a review queue; a single-record endpoint takes the version in If-Match and answers 412. Why: A stale change never overwrites newer state silently.
- Move a row version exactly when the row's served state changes, and never for a label rename. Why: A rename never rejects a user's command.
- Send an edit of an already-pushed record as a correction: its own key, the original's key, and the full edited form. Why: The original's ledger entry stays intact, and the edit replays like any record.
- Decide edit or correct inside one local transaction, and mark a row as pushed before its request goes out. Why: No pass can send a row between the check and the write.
- Hold a record's corrections until the original has its answer, then send them in edit order. Why: The newest form always lands last.
- Send each correction with the row version from the device's last landed write, and route it to the review queue as a version conflict when the server row has moved since. Why: A device never silently undoes a fix made on the web, and the correction waits for a person instead of being lost.
- Keep parked rows in plain local states (pending, flagged, rejected, unverified), and let none of them block the next capture. Why: One stuck record never stops field work.
- Drive the offline mode from the OS network path, with no in-app switch. Why: The app's mode always matches what the phone can do.
- Keep the app online when the path is up but the API is unreachable, and show each screen's load error. Why: A captive portal or a server outage is not the same as no signal.
- Use the manifest request as the reachability probe. Why: One request both checks the link and refreshes the lists.
- Run the drain and the list check on reconnect at most once a minute, and check lists every few minutes while the app is in the foreground. Why: A flapping network causes no storm, and an open app stays fresh.
- Show each cached list as syncing, not on this phone yet, not available for your role, synced and empty, or synced. Why: The user can tell waiting from missing from forbidden.
- Advance last synced only when every list has settled. Why: The time shown never claims a sync that half failed.
- Show queued records beside live history as not synced yet, never in its place. Why: Server data stays the truth, and the user sees what is still on the phone.
- Show a clear reason when the queue stops moving, such as can't send after repeated refusals or cannot sync for a locked tenant. Why: A silent stall looks like lost work.
- Show a recommended update as a dismissible banner, and the minimum build as a blocking screen. Why: Users get time to move before the floor forces them.
- Mint a file's asset id when it is attached, send it on every presign, and skip the upload when the server says it is already confirmed. Why: A lost answer, crash or expired link files the photo once.
- Queue a record's files only after its verdict verifies, linked by the server id the verdict returns. Why: The device cannot know the landed row before the push answers.
- Copy each picked file into app storage at pick time, and store its relative path and SHA-256. Why: The upload survives a moved container and proves the bytes are unchanged.
- Keep a failed file visible with Try again and Remove, fail it at once on a permission or conflict answer, and count only other server refusals toward a cap. Why: No photo is dropped silently or retried forever.

## Sources

- https://developer.android.com/topic/architecture/data-layer/offline-first — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110#name-if-match — checked 2026-12-10
- https://developer.apple.com/documentation/network/nwpathmonitor — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/HTTPPOSTForms.html — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

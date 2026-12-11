# Integrity and Backups

Keeping stored files whole and provable: hashing, delete rules, retention, versioning, replicas and restore.

Updated: 2026-12-10

## Rules

- Hash each file with SHA-256 when it is attached, streamed in chunks, and check the hash again before upload. Why: A file that changed after attach is caught and never sent as evidence.
- Send the client's SHA-256 with the upload as the object checksum, and store it on the file row. Why: S3 rejects bytes whose checksum does not match and keeps the value, while an ETag is no content hash for multipart or KMS-encrypted objects.
- Treat a file as evidence when it is a document or is linked to a financial or compliance record. Why: Evidence follows from what the file is attached to.
- Remove evidence only by soft delete, keeping the row and the object. Why: Accounting and audit records stay whole.
- Decide soft or hard delete on the server from category and links, so only an unlinked image is ever hard-deleted. Why: A client-chosen label once let an evidence file be destroyed.
- Record who removed a file and when, and write an audit entry on every removal. Why: Nobody can say who removed a file otherwise.
- Commit the row removal first, then delete the object, on any hard delete. Why: A failed commit never leaves a row pointing at nothing.
- Keep closed records append-only: accept new files, and allow removal or relinking only to an admin, as an audited soft delete. Why: Files arrive late, and evidence behind a closed record stays fixed.
- Refuse to delete a parent record while live files cite it, or move those files to a reachable parent and record the former link. Why: No file becomes unreachable.
- Expire objects still tagged pending after a 7-day grace window with a lifecycle rule, and clear the tag at confirm as the last step. Why: A lifecycle tag filter matches a key and value that are present, never an absent tag.
- Run a daily reconcile that counts pending uploads by age and reports objects with no row. Why: Silent expiry becomes a number someone can watch.
- Abort incomplete multipart uploads after 7 days in a rule with no tag filter. Why: AWS recommends this rule, abandoned parts are billed and never seen, and the action is refused in tag-filtered rules.
- Turn on bucket versioning with a 90-day noncurrent-version expiry. Why: Any app delete or overwrite can be undone inside that window, and an expiry in a versioned bucket only adds a delete marker until then.
- Grant app credentials no version delete, so an app delete only adds a delete marker. Why: A leaked app key cannot destroy history.
- Write deny-only bucket policies that refuse plain HTTP, version deletes and bucket-setting changes to everyone but named admins. Why: A permission attached by hand later cannot override a deny.
- Replicate production files to a bucket in a second region, with delete-marker replication off. Why: A region loss or a source delete never reaches the copy.
- Lock the replica with Object Lock in GOVERNANCE mode for a year. Why: Copies cannot be removed early, yet an admin can still honor a legal removal.
- Keep the replica in a separate account when account compromise is a threat. Why: An admin in the same account can bypass GOVERNANCE and change both buckets.
- Replicate production only, and keep production files and data out of staging. Why: Backups hold real data alone, and test environments never do.
- Backfill existing objects and re-copy failed ones with S3 Batch Replication. Why: Live replication copies new uploads only.
- Turn on replication metrics and alarm on any failed replication and on latency past an hour, or use Replication Time Control when a 15-minute bound is promised. Why: A broken replica is found before it is needed.
- Back up files and the database separately, and restore a file under its own key by copying the wanted version over the current one. Why: Database backups hold the keys, not the bytes, and AWS advises the copy over deleting the current version.
- Remove a file for good by deleting every version in both buckets, thumbnails included, with an admin's governance bypass on the locked replica. Why: A plain delete only adds a marker, and a locked version refuses a versioned delete without the bypass.
- Drill every restore path after setup and on a schedule, and check that every row's key exists in the replica. Why: A backup counts only once a restore from it has worked.
- Write a SHA-256 manifest into every manual backup and verify it on restore. Why: A backup is proved whole by its checksums, not by its presence.

## Sources

- https://docs.aws.amazon.com/AmazonS3/latest/userguide/Versioning.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lock.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/replication.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-batch-replication-batch.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lifecycle-mgmt.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/intro-lifecycle-rules.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/mpu-abort-incomplete-mpu-lifecycle-config.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/checking-object-integrity.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/checking-object-integrity-upload.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

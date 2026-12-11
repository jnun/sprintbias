# Storage

Server-side file storage: S3-compatible buckets, presigned transfers, file records, image handling and file backups.

Updated: 2026-12-10

## Rules

- Send file bytes straight from the client to the bucket on a short-lived presigned request. Why: The API stays fast and never holds a worker on a large upload.
- Keep one storage service, one set of routes and one table for every kind of file. Why: A fix lands once, and checks cannot drift between copies.
- Keep one database row per file with bucket, key, size, verified MIME type, ETag, tenant, uploader, links, visibility and deleted_at. Why: The database is the index; the bucket holds bytes only.
- Create the file row at confirm, after the stored object is verified. Why: Every row points at bytes that exist.
- Build every object key with one shared function as env prefix, tenant id, category, file id, then the sanitized filename. Why: Keys are predictable, tenant-scoped and checkable at confirm.
- Keep production files in their own bucket, and let development and staging share one disposable bucket split by prefix. Why: A test mistake can never touch production files.
- Give each environment its own IAM role with temporary credentials, scoped to its bucket or prefix. Why: AWS advises roles over stored long-term keys, and a leaked staging credential cannot reach production files.
- Hand clients presigned URLs only, and keep every storage credential on the server. Why: Nothing in a browser or app can sign its own access.
- Filter every file query by tenant in the code, with row-level security as the second layer. Why: One missed filter still cannot leak another tenant's files.
- Keep buckets under Block Public Access, TLS-only through an aws:SecureTransport deny, encrypted at rest, with ACLs disabled (bucket owner enforced). Why: These are AWS's preventive S3 practices, and every read goes through a signed, audited path.
- Serve every download through a signed, expiring URL, files shared across a tenant included. Why: Tenant files are private, so no link to them is ever permanent.
- Sign CDN URLs with a trusted key group, and let only the CDN read the bucket through origin access control. Why: AWS recommends key groups, and a reachable origin lets users bypass the signature.
- Mint a fresh download URL on each read, and store the key, never a URL. Why: URLs expire; the key is the durable reference.
- Return metadata only from list endpoints, and signed URLs from single-file and per-record reads. Why: Lists stay cheap and sign nothing nobody opens.
- Keep each category's allowed extensions, MIME types and size cap as an allowlist in one server config, and give clients that same list. Why: OWASP calls for allowlists and size limits, and a picker never offers a file the server will refuse.
- Decide a file's visibility on the server from its kind and links. Why: A client flag cannot hide evidence from people who can see the record.
- Link a file to a record by the record's UUID, stored in canonical lowercase. Why: Human-facing numbers and tags change, and mixed-case UUIDs miss on text match.
- Give each record one file list, read with no category filter, and show a count equal to that list. Why: A file filed under another category stays visible, and nobody uploads it twice.
- Build one shared upload function per client platform and route every screen through it. Why: Retry, idempotency and error handling are written once.
- Answer storage errors with stable codes, and have clients match the code, never the message. Why: Messages can change without breaking clients.
- Check storage settings and their ranges at startup, and refuse to start when one is missing or out of range. Why: A bad deploy fails before it signs a broken URL.

## Boundary

- Accepts a presign request: category, filename, MIME type, size, an optional client-chosen file id and the intended record links.
- Accepts a confirm with the file id, the key presign returned and the record links; accepts reads by file id or by record, and deletes.
- Returns a presigned POST URL and its fields, then a file record with fresh signed URLs, or a stable error code.
- Guarantees a file row exists only for verified bytes in the caller's tenant, linked only to that tenant's records.
- Guarantees presign and confirm are safe to repeat with the same file id.
- Guarantees evidence files are never hard-deleted by the app, and the bytes survive in a versioned bucket and a locked replica.
- Leaves on-device file caching and upload queues to the mobile and sync layers, which follow the upload contract in uploads.md.

## Dependencies

Need				Choose								Notes
Object store		Amazon S3 or an S3-compatible store	Needs presigned POST, versioning, lifecycle rules, Object Lock and replication
Python client		boto3								One client, created inside the storage service
Image resizing		Pillow								Run ImageOps.exif_transpose before thumbnail
CDN					Amazon CloudFront signed URLs		Optional; trusted key group plus origin access control
Bucket setup		Terraform							Buckets, lifecycle, replication and bucket policies as code
Web image rendering	next/image with unoptimized			For signed and environment-configured hosts

## Sources

- https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html — checked 2026-12-10
- https://docs.aws.amazon.com/prescriptive-guidance/latest/presigned-url-best-practices/additional-guardrails.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/PrivateContent.html — checked 2026-12-10
- https://aws.amazon.com/s3/consistency/ — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/API/sigv4-HTTPPOSTConstructPolicy.html — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

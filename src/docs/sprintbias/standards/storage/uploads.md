# Uploads

The presigned upload and download contract: validation, keys and naming, idempotent retries, pending files and background image work.

Updated: 2026-12-10

## Rules

- Upload in three calls: presign, a direct POST to the bucket, then confirm. Why: The API signs and records; the bucket carries the bytes.
- Sign a presigned POST whose policy pins Content-Type, the pending tag and a content-length-range from 1 byte to the category cap. Why: The bucket itself refuses a wrong type or size, and a tiny valid file still fits.
- Give each signature the shortest life that covers the gap from signing to the request starting, queued and retried uploads included, and sign with credentials that outlive it. Why: A presigned URL is a bearer credential, S3 checks expiry when the request starts and ends it early when the signing credential expires, and a 5-minute upload window failed queued large files in the field.
- Have clients presign again once after a 403 from the bucket. Why: An expired signature is a timing problem, not a rejected file.
- Check the declared type and size at presign, then at confirm read the stored size with a HEAD and the leading bytes with a ranged GET, match the file signature to the allowed type, and delete a mismatch. Why: OWASP treats Content-Type as client-supplied, and a HEAD only echoes it.
- Make the server-checked file UUID the identity in every key, and keep the user's filename only as a suffix sanitized to letters, digits, dot, dash and underscore, with the path stripped and the length capped. Why: OWASP prefers generated names and strict validation of any kept filename.
- Have the client choose a UUID file id and send it on every retry with the same category and filename. Why: Every retry builds the same key, so one pick files one object.
- Answer a presign for an id already confirmed under that key with already_confirmed and no URL. Why: A lost confirm answer ends without a second transfer.
- Answer 409 with a stable code when a confirmed id comes back for a different key or different links. Why: One id naming two files is a client bug to surface, never a silent success.
- Answer an id held by another tenant with a generic 422 code that never names the owner. Why: The id space cannot be probed across tenants.
- Prove ownership at confirm before any bucket call: parse the key by fixed position, rebuild it with the presign key builder from the session tenant and the file id, and require an exact match. Why: A client can only confirm its own tenant's object.
- Check at presign that every linked record exists in the caller's tenant, and answer a missing one with a distinct LINK_NOT_FOUND code. Why: Clients stop uploading bytes that can never link.
- Return the same generic 422 for every confirm ownership failure, without echoing the key. Why: Confirm cannot be used to read or delete another tenant's object.
- Claim the file id with an insert inside a savepoint, and turn a primary-key collision into a 4xx. Why: A race or foreign id never becomes a 500.
- Refuse unknown fields on presign and confirm with a 422. Why: A stale client field fails loudly instead of being dropped.
- Save a parent record and its files in one create request that confirms the files in the parent's transaction. Why: The record and its files land together or not at all.
- Accept an Idempotency-Key header on any create that carries files, and auto-retry only reads or keyed writes. Why: A timed-out create never makes a duplicate record.
- Keep a form open with "saved, file not attached" and a Retry that confirms again with the same id and key when a confirm fails. Why: A failed attach is always visible and recoverable without picking the file again.
- Record an upload intent at presign, and list each user's uploaded but unconfirmed files so clients can offer attach or discard. Why: A file whose confirm never ran can be found before it expires.
- Limit presigns per tenant per hour and check the tenant's storage quota at presign and confirm. Why: Unconfirmed uploads and runaway clients stay bounded.
- Generate thumbnails in a background job after confirm, rotating by EXIF before resizing, and write each one beside its original. Why: Confirm stays fast, and camera photos never show sideways.
- Decode every image with the image library before use, serve other users re-encoded copies with metadata such as location removed, and scan other file types they will open for malware. Why: OWASP recommends rewriting images and scanning uploads, since the declared type does not prove the bytes are safe.
- Keep document photos legible: store the original, or downscale no lower than a 4000 px long edge at high quality. Why: A small target size made long paper documents unreadable.
- Serve downloads from a separate signed URL with Content-Disposition attachment, and serve every non-image type as an attachment. Why: Browsers ignore the download attribute on cross-origin links, and inline HTML or SVG could run script.
- Render signed and environment-configured image URLs with next/image unoptimized, and route only stable hosts listed in remotePatterns through the optimizer. Why: Expiring URLs defeat the optimizer cache, and remotePatterns admits only the hosts it names.

## Sources

- https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html — checked 2026-12-10
- https://docs.aws.amazon.com/prescriptive-guidance/latest/presigned-url-best-practices/additional-guardrails.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html — checked 2026-12-10
- https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ — checked 2026-12-10
- https://pillow.readthedocs.io/en/stable/reference/ImageOps.html — checked 2026-12-10
- https://nextjs.org/docs/app/api-reference/components/image — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/API/sigv4-HTTPPOSTConstructPolicy.html — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10

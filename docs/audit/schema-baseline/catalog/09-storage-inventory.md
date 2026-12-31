# Storage catalog inventory — 2026-12-31

## Buckets

| Bucket | Public | Size limit | MIME allowlist |
|---|---:|---:|---|
| apk | true | unlimited | not restricted |
| certificate-templates | true | unlimited | not restricted |
| media | true | unlimited | not restricted |
| podcast-audio | true | unlimited | not restricted |

## Storage object policies

| Policy | Roles | Command | USING | WITH CHECK |
|---|---|---|---|---|
| Admin delete certificate templates | {public} | DELETE | ((bucket_id = 'certificate-templates'::text) AND is_super_admin()) | — |
| Admin upload certificate templates | {public} | INSERT | — | ((bucket_id = 'certificate-templates'::text) AND is_super_admin()) |
| Authenticated upload media | {public} | INSERT | — | ((bucket_id = 'media'::text) AND (auth.role() = 'authenticated'::text)) |
| Public read certificate templates | {public} | SELECT | (bucket_id = 'certificate-templates'::text) | — |
| Public read media | {public} | SELECT | (bucket_id = 'media'::text) | — |
| Public read podcast audio | {public} | SELECT | (bucket_id = 'podcast-audio'::text) | — |

This is policy metadata only. No storage object names or contents were read.

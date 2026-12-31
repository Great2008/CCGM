# Schema recovery artifact reconciliation

**Date:** 2026-12-31  
**Repository:** `Great2008/CCGM`  
**Development branch:** `blueprint/ccg-world-foundation`  
**Production project:** CCG World Supabase (`gxetxqlzuipiymdmibpt`)  
**Workflow:** [Run #3 — successful](https://github.com/Great2008/CCGM/actions/runs/53047250030)  
**Artifact:** `ccg-world-schema-recovery` (artifact ID `18363727838`)

## Result

The workflow artifact was downloaded and inspected. The schema-only dump restored successfully to the disposable local Supabase stack. Its verification report matches the principal live public-schema counts:

| Object | Recovered dump / restore | Catalog inventory |
|---|---:|---:|
| Public tables | 85 | 85 |
| Public views | 1 | 1 |
| Public functions | 54 | 54 |
| Public RLS policies | 217 | 217 |
| Public non-internal triggers | 15 | 15 |
| Standalone public indexes | 67 | 67 |
| Public enum types | 2 | 2 |

The dump also contains nine functions in the `store_private` schema. These are outside the public-schema inventory above and need their own dependency/security review.

## Artifact integrity and scan

The ZIP contained exactly three files:

| File | Size | SHA-256 |
|---|---:|---|
| `schema.sql` | 294,720 bytes | `7d16a11714102fda1df56f970e512f2300f13d815ec934539f757bce48326b30` |
| `roles.sql` | 297 bytes | `25873cec56a2cc6514e204f420231777f85c03da818caa7090cdcdfa89776ecd` |
| `restore-verification.txt` | 91 bytes | `0078bc4c1f5f63a6f9a44fe4f55ea0d4c08a388743dace1e1d450bf38f880b38` |

The repository's configured scanner patterns were independently run against both SQL files. Both passed with zero findings. Additional checks found no private-key block, credential-bearing PostgreSQL/MySQL/Redis URI, JWT-shaped token, AWS access-key prefix, Supabase secret-key prefix, or configured SQL credential assignment.

This is a useful automated gate, **not proof that the dump contains no secrets**. Function bodies and embedded string literals still require human review before any SQL is committed. The raw dump has therefore **not** been added to Git.

The `roles.sql` file is only 297 bytes and contains role-level statement-timeout settings; it is not a complete export of role definitions, ownership, attributes, grants or default privileges.

## Reconciliation notes

- The recovered dump and local restore agree with the 85 / 1 / 54 / 217 / 15 public object counts.
- The current live catalog query reports **three** public sequences: `census_audit_logs_id_seq`, `census_change_history_id_seq`, and `census_member_seq`. The earlier catalog snapshot listed five; `chronicle_article_revisions_id_seq` and `chronicle_audit_log_id_seq` are not present in the current live sequence inventory. The catalog snapshot is stale for those two entries and has been corrected.
- The live database reports nine installed extensions. The schema dump contains eight `CREATE EXTENSION` statements; the omitted ninth is `plpgsql`, already supplied by PostgreSQL. This is expected, not a missing application extension.
- The dump includes 54 public function definitions and nine `store_private` function definitions, plus the 15 public trigger declarations and one public view.
- The original Store source was found in `Great2008/CCGM-PWA` on branch `feat/ccg-world-store`. All 13 SQL files were copied byte-for-byte (Git blob SHA and size match) into [the recovered source archive](./recovered-store-source/). See [STORE-MIGRATION-SOURCE-RECOVERY.md](./STORE-MIGRATION-SOURCE-RECOVERY.md) for the complete inventory and reconciliation.
- The live migration ledger contains 12 entries: 11 align by name/purpose with source files 0001–0007 and 0010–0013. Source files 0008 (customer order access) and 0009 (entitlement verification) have no corresponding live ledger entries. However, a read-only comparison found that all six routines introduced by those two files have live function bodies matching the recovered source definitions after whitespace normalization. Their code is present in production, but the migration provenance/ledger record is absent or consolidated. Conversely, the ledger contains `store_paystack_confirmation_hardening`, which has no direct numbered source-file match. The exact applied SQL/effects for that ledger entry remain unresolved. The recovered schema must therefore be reconciled with both the source files and the live catalog before a fresh migration chain is assembled.
- No application rows, Auth users, Storage object contents, or secret values were exported or inspected.

## Decisions and next steps

1. Keep the raw dump as a restricted Actions artifact; do not commit it until the function-body and literal review is complete.
2. Reconcile the 13 recovered Store source files against the 12 live ledger entries, especially the unmatched `store_paystack_confirmation_hardening` entry and the missing ledger provenance for 0008/0009. Their six function bodies are present and match live definitions, but grants/policies/dependencies and the original deployment sequence still need review. Preserve the recovered originals unchanged.
3. Review the nine `store_private` functions and all 54 public functions, prioritising SECURITY DEFINER entry points, search_path, execute grants, and profile/census/Chronicle operations.
4. Compare the recovered dump against the catalog extracts object-by-object, including grants, defaults, sequence ownership, extensions and managed-schema dependencies.
5. Prepare a baseline strategy only after the source/ledger divergence and pre-Store schema history are understood. Test it in a fresh disposable local database before any Supabase branch or production action.
6. Keep the critical profile privacy and prayer visibility remediation as separately reviewed work; this reconciliation did not change either.

**Production impact:** none. Source recovery and documentation changes were made only on the CCGM development branch. The only production queries were read-only catalog/function-definition comparisons; no SQL DDL or DML was executed against production. No production schema, data, migration ledger, Auth settings, Storage settings, or deployments were changed.


## Follow-up: Store privilege review (2026-12-31)

See [STORE-PRIVILEGE-REVIEW.md](./STORE-PRIVILEGE-REVIEW.md) for the detailed read-only comparison of live Store function bodies, effective ACLs, schema usage, RLS and remaining security questions. Key result: live Paystack confirmation ACLs match the service-role-only restrictions already present in source files 0006/0007, but this does not reconstruct the exact unmatched hardening migration. Files 0008/0009 have matching live function bodies and effective grants, although email-confirmation behavior, moderator suspension handling and broad table grants still need review.

A clean-room replay has not been attempted because the available schema dump is post-Store rather than a pre-Store baseline, the exact unmatched migration SQL remains missing, and the current execution environment lacks PostgreSQL/Supabase CLI/container tooling. No production changes were made.


## Follow-up: deployed Store Edge Functions

See [STORE-EDGE-FUNCTION-REVIEW.md](./STORE-EDGE-FUNCTION-REVIEW.md) for read-only review of the three deployed Store Edge Functions. The payment webhook validates HMAC-SHA512 and independently verifies with Paystack; the browser-return verifier also independently verifies with Paystack. Both use the service-role-only database RPC. The live checkout idempotency unique index is confirmed. Public endpoint rate limiting/abuse controls and failure/retry tests remain outstanding. No deployed function or production setting was changed.

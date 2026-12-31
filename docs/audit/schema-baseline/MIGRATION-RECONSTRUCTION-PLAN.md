# Migration reconstruction — recovery findings and safe baseline plan

**Date:** 2026-12-31  
**Repository:** `Great2008/CCGM`  
**Branch:** `blueprint/ccg-world-foundation`  
**Supabase project:** CCG World production (`gxetxqlzuipiymdmibpt`)  
**Production access during this milestone:** read-only

## 1. Historical Store migration source recovery

The original Store migration source has now been located in the separate repository `Great2008/CCGM-PWA`, branch `feat/ccg-world-store`, at `store/supabase/migrations/`.

All 13 files were copied without modification to [the recovered source archive](./recovered-store-source/). Git blob SHA and byte-size comparisons confirm **13/13 exact matches** against the source repository. The source and destination are recorded in [STORE-MIGRATION-SOURCE-RECOVERY.md](./STORE-MIGRATION-SOURCE-RECOVERY.md).

The live Supabase ledger still contains 12 entries. Eleven align by name/purpose with files 0001–0007 and 0010–0013. Two source files (`0008_store_customer_order_access.sql` and `0009_store_entitlement_verification.sql`) do not have matching ledger entries. However, a read-only comparison of all six routines introduced by those files shows their live production function bodies match the recovered source definitions after whitespace normalization. This indicates the code is present in production, but its migration provenance/ledger record is missing or consolidated. Conversely, the ledger contains `store_paystack_confirmation_hardening`, for which there is no direct numbered source-file match.

This remains a source/ledger divergence. Do not assume the full effects of 0008/0009 are represented solely by those six routines, or that the hardening migration's contents are identical to any other source file. A name/purpose match alone does not prove the exact SQL body applied to production.

### Required reconciliation

1. Compare the hardening migration's live function definitions and grants against files 0006 and 0007 and the source branch history.
2. Determine why the 0008/0009 routines are present in production while their migration versions are absent from the ledger; then compare grants, policies, dependencies and application callers.
3. Determine whether the two extra files are later source-only additions, whether they were applied outside the migration ledger, or whether the ledger was altered/incomplete.
4. Preserve the 13 source files exactly as recovered; do not rewrite them to fit the ledger.
5. After reconciliation, replay a verified chain in a fresh disposable Supabase environment and compare it with the recovered schema.
6. Only then place verified files in the canonical migration directory or define a fresh-environment baseline strategy. Do not repair or rewrite the production ledger as part of this work.

## 2. Recovered schema and function review boundary

The schema-only recovery artifact was downloaded and its contents inspected. It contains:
- `schema.sql` (294,720 bytes)
- `roles.sql` (297 bytes)
- `restore-verification.txt` (91 bytes)

The schema restored in the disposable local Supabase stack. The configured secret scanner passed, but that is not a complete manual security review. The raw SQL remains outside Git.

The committed function inventory records 54 public functions. It identifies 41 public `SECURITY DEFINER` functions. Nine additional functions are in `store_private`; they are included in the raw artifact but not in the public function inventory.

### Required review order

1. **Privileged public entry points:** all 41 public `SECURITY DEFINER` functions, beginning with membership/census approval and transfer functions, profile/admin helpers, Chronicle functions, and trigger functions.
2. **Store RPC gateway:** the public Store functions and the nine `store_private` functions. Verify callers, role checks, idempotency, payment verification, transaction boundaries, and search-path pinning.
3. **Trigger and event functions:** verify trigger ownership, execution privileges, side effects, and any external/network calls.
4. **Views and RLS interactions:** especially `studio_community` and functions that return member/profile information.
5. **Embedded literals:** review all function bodies for keys, URLs containing credentials, email addresses, private endpoints, fixed tokens, and environment-specific values.

The function inventory shows multiple functions with default or empty `search_path` settings, and multiple `SECURITY DEFINER` functions whose execute privileges include `anon` or `authenticated`. Those are review flags, not automatic proof of exploitability. No bulk privilege revocation or function rewrite is authorised by this documentation task.

## 3. Recommended baseline strategy

A safe reproducible history needs to represent both the pre-Store application schema and the Store changes without falsifying the existing remote ledger.

### Preferred path — recover originals

1. Recover and verify all 12 original Store migration files.
2. Identify the source-of-truth migration history for the pre-Store application schema. The current 12-entry ledger does not represent the entire live schema.
3. Construct a baseline for a fresh database that creates the pre-Store schema at a point before the first Store migration.
4. Append the 12 original Store migrations in their exact ledger order.
5. Reconcile extension, role, storage, Auth, and Supabase-managed dependencies separately.
6. Replay the chain in a fresh disposable Supabase stack; compare object definitions and catalog counts with the recovered schema.
7. Only after replay succeeds, decide how the baseline and history should be adopted by fresh environments. Existing production migration history must remain unchanged.

### Fallback — verified squashed snapshot

If the historical Store SQL cannot be recovered, prepare a clearly labelled **squashed current-state baseline** for fresh environments only. It must be generated from reviewed schema DDL, not assembled by copying incomplete catalog snippets. It must include the necessary dependency setup and be replay-tested against a fresh disposable project.

This fallback is not a replacement for the 12 historical files and must not be applied to the existing production project. Existing environments need an explicit, separately reviewed adoption/ledger strategy to avoid duplicate DDL and migration drift.

## 4. Hard gates before any migration is considered complete

- All 85 public tables, 1 public view, 54 public functions, 217 public policies, 15 public triggers, 2 public enums, and required sequences are accounted for.
- All nine `store_private` functions and their schema dependencies are accounted for.
- All nine installed extensions are reconciled, including platform-provided `plpgsql`.
- Roles, ownership, grants, default privileges, column-level privileges, and search paths are reviewed.
- Storage bucket policies and required Auth/Storage managed dependencies are documented and tested with synthetic fixtures.
- No member, application, Auth-user, or Storage-object production data is copied into development.
- A clean-room restore succeeds and a structural comparison report is retained.
- The security review signs off on privileged functions, views, RLS, and public data exposure.
- No production migration, branch creation, ledger repair, or deployment occurs without a separate explicit approval.

## 5. Current disposition

| Work item | Status |
|---|---|
| Download and inspect schema-only artifact | Complete |
| Verify local schema restore | Complete |
| Reconcile live migration ledger | Complete |
| Recover original Store migration sources | Complete: 13 exact source files archived; see reconciliation report |
| Commit raw production SQL/function bodies | Blocked pending security review |
| Review 41 public SECURITY DEFINER function bodies | Not complete |
| Review nine `store_private` function bodies | Not complete |
| Reconcile 13 source files against 12 live ledger entries and clean-room replay | In progress; 2 source-only files and 1 unmatched ledger entry require resolution |
| Change production schema or migration ledger | Not performed |

**Production impact:** none. This report records findings and a safe execution plan only.


## Update — Store function/privilege reconciliation

A read-only follow-up review is recorded in [STORE-PRIVILEGE-REVIEW.md](./STORE-PRIVILEGE-REVIEW.md). The live Paystack private routine and public gateway ACLs match the restrictions already present in recovered files 0006/0007 (service_role only), but the exact SQL for the unmatched `store_paystack_confirmation_hardening` ledger entry is still unavailable. Do not infer its full effects from current ACLs.

The six functions from files 0008/0009 match live definitions and effective execution grants. Additional review flags: guest-order claiming relies on Auth email-confirmation behavior that has not yet been verified; moderator authorization does not consistently consult the profile suspension flag; Store table-level grants to anon/authenticated are broad even though RLS is enabled. No grants or functions were changed.

Clean-room replay remains blocked: the available dump is post-Store, the pre-Store baseline and exact hardening SQL are missing, and this execution environment has no PostgreSQL/Supabase CLI or container runtime. No replay was attempted. Recover the missing provenance and pre-Store baseline before selecting an isolated replay target.


## Update — deployed Store Edge Function review

The deployed `store-checkout`, `store-payment-verify` and `store-paystack-webhook` sources have now been reviewed read-only. See [STORE-EDGE-FUNCTION-REVIEW.md](./STORE-EDGE-FUNCTION-REVIEW.md). The webhook verifies the Paystack HMAC signature and independently verifies the transaction; the browser-return endpoint independently verifies the transaction; both call the service-role-only payment RPC. A live partial unique index on `store_orders.idempotency_key` is confirmed. Remaining concerns are public-endpoint rate limiting/abuse monitoring, concurrent duplicate handling, failed-initialization expiry and retry testing. Auth email-confirmation configuration and frontend callers for customer-claim/moderator RPCs remain unverified.

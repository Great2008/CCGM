# Migration reconstruction — recovery findings and safe baseline plan

**Date:** 2026-12-31  
**Repository:** `Great2008/CCGM`  
**Branch:** `blueprint/ccg-world-foundation`  
**Supabase project:** CCG World production (`gxetxqlzuipiymdmibpt`)  
**Production access during this milestone:** read-only

## 1. Historical migration source recovery

The live Supabase migration ledger was queried again and returned these 12 versions:

| Version | Migration |
|---|---|
| 20261225074410 | ccg_world_store_foundation |
| 20261225083752 | store_use_existing_ccg_world_roles |
| 20261225151424 | store_secure_checkout_reservations |
| 20261225151517 | store_checkout_rpc_gateway |
| 20261225151655 | store_checkout_reservation_expiry |
| 20261225153112 | store_paystack_payment_confirmation |
| 20261225153140 | store_paystack_confirmation_gateway |
| 20261225153214 | store_paystack_confirmation_hardening |
| 20261225173253 | store_lazy_checkout_expiry |
| 20261225185947 | store_email_outbox |
| 20261225210602 | store_admin_order_fulfilment |
| 20261225210704 | store_admin_fulfilment_requires_paid_order |

The expected files under `supabase/migrations/<version>_<name>.sql` are absent from the development branch. Repository code search for the four distinctive migration identifiers returned no indexed matches. A search of available repository branches found no branch matching `store`. The accessible recent commit search did not identify the migration source commits.

**Conclusion:** original SQL sources have not been recovered from the currently accessible repository search/history. This is not proof they do not exist in another repository, a local checkout, a developer's backup, or an unindexed commit.

Do not recreate historical files from the present-day schema and pretend they are the originals. Do not mark any migration as applied or alter the remote migration ledger to make the repository appear consistent.

### Recovery sources still worth checking

1. Any local developer checkout or archived clone that may contain `supabase/migrations/`.
2. GitHub repositories/forks or branches used when Store was implemented.
3. Supabase CLI migration files from the machine that originally deployed Store.
4. CI artifacts or release archives from the Store implementation period.
5. Developer backups containing the original SQL.

If original files are found, compare their contents and hashes with the live schema and the 12 ledger versions before restoring them to source control.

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
| Search accessible repository sources for original Store migrations | No source found |
| Commit raw production SQL/function bodies | Blocked pending security review |
| Review 41 public SECURITY DEFINER function bodies | Not complete |
| Review nine `store_private` function bodies | Not complete |
| Build a clean-room migration chain | Not started; source-history blocker |
| Change production schema or migration ledger | Not performed |

**Production impact:** none. This report records findings and a safe execution plan only.

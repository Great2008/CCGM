# CCG World live schema baseline — catalog consolidation

**Captured:** 2026-12-31  
**Source:** Connected CCG World Supabase production project, PostgreSQL 17.6.1  
**Method:** Read-only PostgreSQL catalog queries and Supabase metadata APIs.  
**Data handling:** No application table rows, auth user records, storage object contents, credentials or secret values were queried.

## What has been consolidated

The `catalog/` directory contains the structural metadata that could be safely and reliably extracted through the available read-only catalog interface:

| File | Contents |
|---|---|
| `00-types-sequences.sql` | Two public enums and three public sequences, including known sequence ownership (reconciled against the recovered dump) |
| `01-tables-columns.sql` | Column definitions, types, defaults, nullability, identity/generated attributes for all 85 public tables |
| `02-constraints.sql` | 300 table constraints: primary keys, foreign keys, unique and check constraints |
| `03-indexes.sql` | 67 standalone public indexes; the other 118 constraint-backed indexes are represented by the constraints file (185 total) |
| `04-rls-policies.sql` | RLS enablement for all 85 public tables and all 217 public-schema policies |
| `05-triggers.sql` | Definitions for 15 non-internal public-table triggers |
| `06-view-and-types.sql` | Definition of the public view |
| `07-table-grants.csv` | Table-level grants for anon, authenticated and service_role (256 role/table rows) |
| `08-function-inventory.csv` | Signatures, return types, language, SECURITY DEFINER flag, function configuration and anon/authenticated execute checks for all 54 public functions |
| `09-storage-inventory.md` | Four bucket configurations and six storage-object policies |
| `10-extensions.csv` | Nine installed extensions, versions and schemas |

The live public schema inventory includes 85 tables, one view and 54 functions. All 85 tables have RLS enabled. There are 217 policies covering 84 tables; `store_email_outbox` has RLS enabled but no policy.

## Important: this is not yet a replayable baseline

These files are **catalog extracts for review**, not a migration and not safe to apply as a single script. Do not run them against production or assume they create a faithful development database.

The following dependencies or metadata are not yet represented completely:

1. Function and trigger-function bodies are present in the recovered artifact, but are not committed to this catalog directory. Review all 54 public functions and nine `store_private` functions, including privilege/search_path behaviour and embedded literals, before committing any bodies to Git.
2. Dependencies outside the dumped schemas, including Supabase-managed objects and any external services invoked by functions. Trigger declarations alone are not sufficient without their function dependencies.
3. Exact column-level grants, default privileges, schema/database grants, ownership and role attributes.
4. Complete sequence state/last values and every ownership/dependency edge.
5. Extension creation/configuration and required Supabase-managed schemas/roles.
6. Storage schema/table definitions and all bucket metadata beyond the captured bucket fields.
7. Auth schema, auth configuration, hooks, templates, MFA settings, JWT configuration, and auth/storage internal dependencies.
8. Realtime publication membership, cron jobs, network jobs, vault references, edge functions, secrets and external integrations.
9. View security options, comments, policies/grants on views and object comments.
10. Existing data is intentionally not included. A faithful test environment needs synthetic fixtures, not a copy of personal/member data.

### Ordering and dependency caveats

The SQL files are split for review. Even in the apparent dependency order (types/sequences → tables → constraints → indexes → RLS/policies → triggers → view), the set is not self-contained because referenced functions, extensions, roles, storage internals and managed Supabase objects are not fully captured. Some constraints and defaults may depend on extensions or functions not declared in this directory.

## Migration-history reconciliation

The connected project's migration ledger contains these 12 versions:

```text
20261225074410 ccg_world_store_foundation
20261225083752 store_use_existing_ccg_world_roles
20261225151424 store_secure_checkout_reservations
20261225151517 store_checkout_rpc_gateway
20261225151655 store_checkout_reservation_expiry
20261225153112 store_paystack_payment_confirmation
20261225153140 store_paystack_confirmation_gateway
20261225153214 store_paystack_confirmation_hardening
20261225173253 store_lazy_checkout_expiry
20261225185947 store_email_outbox
20261225210602 store_admin_order_fulfilment
20261225210704 store_admin_fulfilment_requires_paid_order
```

The corresponding SQL files were not found at the expected `supabase/migrations/<version>_<name>.sql` paths on the development branch. The wider live schema is therefore not represented by the remote migration ledger. Do not create a Supabase development branch from this incomplete history.

## Security observations to carry into test design

- Anonymous role has table-level SELECT on `public.profiles` and SELECT on all its columns, including sensitive personal and administrative fields. This combines with an unconditional anonymous SELECT policy. Treat as a critical privacy exposure.
- Anonymous role also has broad table-level privileges on profiles; role-specific grants need a least-privilege redesign.
- `studio_community` is reported by the Supabase advisor as a SECURITY DEFINER view.
- Prayer requests and replies have unconditional public-read policies.
- 41 public functions are SECURITY DEFINER; review each entry point, function body, effective grants and fixed search_path individually. Do not mass-revoke.
- All four storage buckets are currently public. Confirm the intended exposure of every bucket before changing it.

## Next safe gate

1. **Completed:** obtain and locally restore a trusted schema-only dump; scan both SQL files for configured credential patterns. See `RECOVERY-RECONCILIATION.md`.
2. **In progress:** reconcile the dump with this catalog extract and the 12 migration ledger entries; recover the missing historical migration sources or create a carefully reviewed baseline migration strategy.
3. **Completed for the recovered dump:** the workflow restored it to a disposable local Supabase stack and verified the public object counts. A clean-room replay from a Git migration baseline is still outstanding.
4. Seed only synthetic test identities and fixtures.
5. Test profile privacy, certificate verification, membership approval, prayer visibility, SECURITY DEFINER functions/views and storage access.
6. Only then prepare a separately reviewed production remediation plan with backup, rollback and explicit approval.

**Production impact:** none. This work only read catalog metadata and committed documentation/inventory files to the development branch.


## Supported full-dump recovery workflow

A manually triggered GitHub Actions workflow has been added at `.github/workflows/schema-recovery.yml`. It uses the supported Supabase CLI `supabase db dump` command (which invokes the Supabase-filtered `pg_dump` workflow) rather than trying to reconstruct the database from catalog queries alone.

### One-time repository setup

In the repository's GitHub Settings → Secrets and variables → Actions, create this **repository Actions secret**:

- Name: `CCG_WORLD_SUPABASE_DB_URL`
- Value: the PostgreSQL connection string copied from the CCG World Supabase Dashboard's **Connect** panel. Prefer the session pooler connection when direct IPv6 connectivity is unavailable.

Do not paste the connection string into chat, commit it, add it as a workflow input, or place it in a normal repository variable. The workflow reads it only as a masked Actions secret.

### Run

Open GitHub → Actions → **Recover and test CCG World schema baseline** → Run workflow, selecting `blueprint/ccg-world-foundation`.

The workflow:
1. Exports role definitions and a schema-only SQL dump from production. It does not request table data.
2. Scans both SQL files for common credential patterns and suppresses matched values in logs.
3. Starts a disposable local Supabase stack using the committed `supabase/config.toml`.
4. Restores the role and schema DDL into that isolated local database inside one transaction.
5. Reports counts for public tables, views, functions, policies and triggers.
6. Uploads the schema dump and verification report as a GitHub Actions artifact governed by repository access permissions, with seven-day retention, then stops the local stack.

The workflow does not write to the production database. It does not upload data dumps, auth users, storage objects or application records.

### Limits and security notes

- A clean result from the custom scanner is a useful gate, not a mathematical guarantee that every possible secret has been found. Review the dump before promoting it into source control.
- The CLI schema dump excludes Supabase-managed schemas such as Auth and Storage. It does not restore Auth provider settings, JWT/API secrets, storage objects, Vault secrets, cron jobs, Edge Functions or external integrations. The six custom Storage object policies captured in the catalog inventory still need to be re-applied to a disposable test stack if storage behaviour is under test.
- The isolated restore may fail if the project uses an extension or platform-specific object unavailable in the local stack. Treat that failure as a reconciliation finding; do not weaken production or silently drop the object.
- The workflow intentionally does not commit the generated dump automatically. After it succeeds, inspect the artifact, run a stronger repository secret scan, reconcile object counts and definitions against the catalog inventory, then commit only reviewed schema DDL.
- No production data is copied. Future authorization tests must use synthetic identities and fixtures.

**Execution status (2026-12-31):** workflow run [#3](https://github.com/Great2008/CCGM/actions/runs/53047250030) succeeded on `main` at `c5040e88e1b0665983ee5cc1ada9d2b25a649b42`. The artifact was downloaded and reviewed; no production database changes have been made.


## Recovered Store migration sources

The original 13 Store SQL files have been recovered byte-for-byte from `Great2008/CCGM-PWA` branch `feat/ccg-world-store` and archived in [recovered-store-source](./recovered-store-source/). See [STORE-MIGRATION-SOURCE-RECOVERY.md](./STORE-MIGRATION-SOURCE-RECOVERY.md) for source hashes, static checks, and live-ledger reconciliation.

**Important:** the 13 source files do not map one-to-one to the 12 live migration ledger entries. All six routines in source files 0008/0009 match their live production function bodies, but their migration provenance is absent from the ledger. The ledger's `store_paystack_confirmation_hardening` entry remains unmatched. Do not copy the recovered files into an active migration chain or replay them against production until this discrepancy is resolved and a clean-room replay passes.




### Consolidated Store source reference

The 13 recovered Store SQL files are also assembled in [`STORE-CONSOLIDATED-RECOVERED-SQL-REFERENCE.md`](./STORE-CONSOLIDATED-RECOVERED-SQL-REFERENCE.md). This is a **non-deployable Markdown reference**, not a migration. It preserves each source file in a fenced SQL block and records the unresolved ledger/source gaps. Do not execute or move it into `supabase/migrations/`; the live database already contains Store schema and data.

## Store function and privilege follow-up

The read-only follow-up review is documented in [STORE-PRIVILEGE-REVIEW.md](./STORE-PRIVILEGE-REVIEW.md). It confirms the live Paystack function ACLs match the service-role-only restrictions in recovered files 0006/0007, and confirms live function/grant alignment for files 0008/0009. It also records unresolved questions around the missing hardening migration source, Auth email confirmation, moderator suspension, and broad Store table grants. The migration plan and reconciliation report have been updated. Clean-room replay remains blocked until the pre-Store baseline and exact migration provenance are recovered.


## Deployed Store Edge Function review

The deployed checkout, browser-return payment verifier and Paystack webhook were reviewed read-only. Findings and trust-boundary notes are recorded in [STORE-EDGE-FUNCTION-REVIEW.md](./STORE-EDGE-FUNCTION-REVIEW.md). The webhook verifies HMAC-SHA512 and independently verifies the transaction with Paystack; the browser-return verifier independently verifies the transaction before using the service-role-only RPC. The live orders table has a partial unique index on non-null idempotency keys. All three guest-facing functions have JWT gateway verification disabled by design, so rate limiting/abuse monitoring and retry/race tests remain required. No Edge Function was invoked or changed.


## Disposable Store reconciliation test

The repository now includes [a GitHub Actions workflow](../../../.github/workflows/store-disposable-reconciliation.yml) modelled on the disposable PostgreSQL testing approach in `Great2008/sage-ai-platform`. It downloads the existing schema-only recovery artifact, starts an ephemeral local Supabase stack, restores only schema/role DDL, confirms that Store customer/payment tables contain no rows, reapplies recovered source migrations 0008 and 0009 inside that disposable database, and checks the six routine security modes, pinned search paths, and execution grants. The workflow does not connect to production and does not create a paid Supabase branch.

The exact `store_paystack_confirmation_hardening` SQL is still unavailable. Since the live Paystack function definitions and ACLs already match the verified source 0006/0007 security boundary, no speculative replacement migration has been created. Files 0008/0009 are likewise already represented in the current-state schema snapshot, so the test validates their repeatability and grants rather than adding duplicate production migrations.


## Disposable Store lifecycle and concurrency tests

The disposable reconciliation workflow now seeds synthetic Store records and exercises concurrent checkout retries, duplicate Paystack confirmation, and concurrent reservation expiry. The first run reproduced a real checkout idempotency race: one of 16 simultaneous requests received a unique-key violation even though the unique index prevented duplicate orders and inventory was reserved once.

A candidate transaction-scoped advisory-lock fix is archived at [0014_store_checkout_idempotency_concurrency.sql](./proposed-store-hardening/0014_store_checkout_idempotency_concurrency.sql). It is applied **only inside the disposable test database** after the baseline race is measured. The test then repeats the 16-request race and verifies one consistent order/payment result and one stock reservation. It also checks that eight concurrent duplicate payment confirmations produce one receipt and one event ticket, and that four expiry workers release stock once without changing a paid order.

**Important:** the proposed SQL is not an active Supabase migration, has not been applied to production, and must receive separate review and explicit approval before any production migration is prepared. The workflow continues to use synthetic fixtures only and stops the local database after each run.


## Checkout idempotency migration and Edge Function test preparation

A narrow checkout-only SQL candidate is archived at `proposed-store-hardening/0014_store_checkout_idempotency_only.sql`. Unlike the earlier broad candidate, it changes only `store_private.create_checkout_order` by taking a transaction-scoped advisory lock on the idempotency key before the existing-order lookup. It does not alter expiry scheduling. The disposable lifecycle workflow now applies this narrow candidate for its post-fix concurrency test.

The deployed Store Edge Function sources were retrieved read-only from Supabase (store-checkout v6, store-payment-verify v4, store-paystack-webhook v4). They are not tracked in this repository's `supabase/functions` tree, so a runnable Deno integration suite cannot safely be added here without first bringing the exact function sources into the application repository and refactoring their provider/database dependencies for deterministic mocks. The scenario matrix and release gates are documented in `STORE-EDGE-INTEGRATION-TEST-PLAN.md`. No Edge Function was deployed or changed.

The SQL candidate is deliberately not in `supabase/migrations`: this repository has no Store migration workspace and the Supabase CLI migration generator was unavailable in this session. A proper timestamped migration must be generated in the application repository with the Supabase CLI, reviewed, replayed on a disposable database, and separately approved before production application.

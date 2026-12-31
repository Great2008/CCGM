# CCG World live schema baseline — catalog consolidation

**Captured:** 2026-12-31  
**Source:** Connected CCG World Supabase production project, PostgreSQL 17.6.1  
**Method:** Read-only PostgreSQL catalog queries and Supabase metadata APIs.  
**Data handling:** No application table rows, auth user records, storage object contents, credentials or secret values were queried.

## What has been consolidated

The `catalog/` directory contains the structural metadata that could be safely and reliably extracted through the available read-only catalog interface:

| File | Contents |
|---|---|
| `00-types-sequences.sql` | Two public enums and five public sequences, including known sequence ownership |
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

1. Full function and procedure bodies (54 definitions). These need a source review and secret scan before committing bodies to Git.
2. Trigger function bodies and their dependencies. Trigger declarations alone cannot recreate the triggers' behaviour.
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

1. Obtain a trusted full schema dump through a supported Supabase CLI/pg_dump workflow, with function bodies scanned for hard-coded secrets before any source is committed.
2. Reconcile the dump with this catalog extract and the 12 migration ledger entries; recover the missing historical migration sources or create a carefully reviewed baseline migration strategy.
3. Build a disposable isolated database from the reconciled baseline and verify schema object counts and definitions.
4. Seed only synthetic test identities and fixtures.
5. Test profile privacy, certificate verification, membership approval, prayer visibility, SECURITY DEFINER functions/views and storage access.
6. Only then prepare a separately reviewed production remediation plan with backup, rollback and explicit approval.

**Production impact:** none. This work only read catalog metadata and committed documentation/inventory files to the development branch.

# Store migration source recovery

**Date:** 2026-12-31  
**Destination:** `Great2008/CCGM`  
**Branch:** `blueprint/ccg-world-foundation`  
**Source:** `Great2008/CCGM-PWA`, branch `feat/ccg-world-store`  
**Source directory:** [store/supabase/migrations](https://github.com/Great2008/CCGM-PWA/tree/feat/ccg-world-store/store/supabase/migrations)  
**Recovered directory:** [recovered-store-source](https://github.com/Great2008/CCGM/tree/blueprint/ccg-world-foundation/docs/audit/schema-baseline/recovered-store-source)

## Result

All **13 original SQL files** from the source directory have been copied into the CCGM development branch under `docs/audit/schema-baseline/recovered-store-source/`.

The Git blob SHA and byte size for every destination file were compared with the corresponding source file. **13 of 13 match exactly**. No SQL was rewritten, renumbered, or silently edited during recovery.

These files are retained in a clearly labelled recovery archive, not yet installed as active `supabase/migrations` entries. This avoids falsely claiming they match the live migration ledger before the differences below are resolved.

## Source files recovered

| Source file | Bytes | Verification |
|---|---:|---|
| `0001_store_foundation.sql` | 17,422 | Exact Git blob match |
| `0002_store_existing_ccg_roles.sql` | 1,019 | Exact Git blob match |
| `0003_store_secure_checkout.sql` | 8,906 | Exact Git blob match |
| `0004_store_checkout_rpc_gateway.sql` | 528 | Exact Git blob match |
| `0005_store_checkout_reservation_expiry.sql` | 1,987 | Exact Git blob match |
| `0006_store_paystack_payment_confirmation.sql` | 6,385 | Exact Git blob match |
| `0007_store_paystack_confirmation_gateway.sql` | 620 | Exact Git blob match |
| `0008_store_customer_order_access.sql` | 1,355 | Exact Git blob match |
| `0009_store_entitlement_verification.sql` | 6,614 | Exact Git blob match |
| `0010_store_lazy_checkout_expiry.sql` | 9,174 | Exact Git blob match |
| `0011_store_email_outbox.sql` | 1,084 | Exact Git blob match |
| `0012_store_admin_order_fulfilment.sql` | 1,499 | Exact Git blob match |
| `0013_store_admin_fulfilment_requires_paid_order.sql` | 1,440 | Exact Git blob match |

## Reconciliation with the live Supabase ledger

The live CCG World project currently records 12 migration entries. Comparison by migration purpose/name gives this result:

| Live ledger entry | Candidate source file | Finding |
|---|---|---|
| `ccg_world_store_foundation` | `0001_store_foundation.sql` | Name/purpose aligns |
| `store_use_existing_ccg_world_roles` | `0002_store_existing_ccg_roles.sql` | Name/purpose aligns |
| `store_secure_checkout_reservations` | `0003_store_secure_checkout.sql` | Name/purpose aligns |
| `store_checkout_rpc_gateway` | `0004_store_checkout_rpc_gateway.sql` | Name/purpose aligns |
| `store_checkout_reservation_expiry` | `0005_store_checkout_reservation_expiry.sql` | Name/purpose aligns |
| `store_paystack_payment_confirmation` | `0006_store_paystack_payment_confirmation.sql` | Name/purpose aligns |
| `store_paystack_confirmation_gateway` | `0007_store_paystack_confirmation_gateway.sql` | Name/purpose aligns |
| `store_paystack_confirmation_hardening` | No direct numbered source-file match | Unresolved |
| `store_lazy_checkout_expiry` | `0010_store_lazy_checkout_expiry.sql` | Name/purpose aligns |
| `store_email_outbox` | `0011_store_email_outbox.sql` | Name/purpose aligns |
| `store_admin_order_fulfilment` | `0012_store_admin_order_fulfilment.sql` | Name/purpose aligns |
| `store_admin_fulfilment_requires_paid_order` | `0013_store_admin_fulfilment_requires_paid_order.sql` | Name/purpose aligns |

The source branch also contains two additional migrations with no corresponding entry in the live ledger:

- `0008_store_customer_order_access.sql`
- `0009_store_entitlement_verification.sql`

Therefore the source folder and live ledger are **not a one-to-one historical match**: 11 entries align by purpose/name, two source files are not represented in the current ledger, and one ledger entry (`store_paystack_confirmation_hardening`) has no direct numbered source file. A purpose/name match is not proof that a particular SQL body is byte-for-byte what was applied to production.

## Safety and next steps

1. Keep these 13 recovered files unchanged as source evidence.
2. Inspect the hardening ledger entry against the live function definitions and source branch history to determine whether its changes were folded into another source file, applied manually, or stored elsewhere.
3. Compare the two extra migrations (0008 and 0009) against live objects and application callers. Do not apply them to production merely because they exist in the source branch.
4. Perform a static security review of every recovered SQL file, including grants, SECURITY DEFINER routines, search_path, RLS, idempotency, checkout/payment trust boundaries, and any environment-specific assumptions.
5. Replay only a reconciled chain in a fresh disposable Supabase environment, then compare its catalog with the schema-only recovery artifact.
6. Only after clean-room replay succeeds, decide how to place verified migration files under the canonical `supabase/migrations` path. Do not rewrite the production migration ledger or run migrations against production as part of this recovery.

**Production impact:** none. This recovery read public GitHub source and wrote files/documentation only to the CCGM development branch. No SQL was executed against production; no production schema, data, migration ledger, Auth, Storage, or deployment was changed.


## Read-only comparison with the live Store schema

A read-only production catalog check found the expected Store tables and routines. More importantly, the SQL function bodies for all six routines introduced by source files 0008 and 0009 were compared with `pg_get_functiondef` from the live database after whitespace normalization:

- `store_private.claim_customer_orders`
- `public.store_claim_customer_orders`
- `store_private.search_store_entitlements`
- `store_private.process_store_entitlement`
- `public.store_search_entitlements`
- `public.store_process_entitlement`

**All six live function bodies match their recovered source definitions.** This establishes that the substantive 0008/0009 function code is present in production even though those migration names are absent from the remote ledger. It does not establish when or by which migration/manual operation those definitions were installed.

The live `store_private.confirm_paystack_payment` body also matches source file 0006 after whitespace normalization. The public Paystack gateway exists and delegates to that private function; exact body equivalence for the gateway is not marked as verified in this report.

## Static source checks

A lightweight static scan of all 13 recovered files found:

- No `DROP TABLE/SCHEMA/FUNCTION/POLICY/TRIGGER/TYPE/EXTENSION`, `TRUNCATE`, or `DELETE FROM` statements.
- No matches for the limited credential patterns checked (common Paystack secret-key prefixes, private-key blocks, or credential-bearing PostgreSQL URLs). This is not a complete secret audit.
- SECURITY DEFINER routines are present and require full privilege/call-path review.
- File 0010 contains conditional removal of the named `store-expire-checkout-reservations` pg_cron job. This is an environment-level side effect to account for during replay; the replay should be isolated from any production scheduler.
- File 0011 is table/grant/RLS DDL and contains no function definition requiring a function search_path setting.

These are static checks, **not a successful SQL replay**. The recovered SQL has not been executed against production. A syntax/dependency replay and structural comparison in a fresh disposable Supabase environment remain required.

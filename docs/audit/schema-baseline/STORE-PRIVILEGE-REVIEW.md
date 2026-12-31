# Store privilege and function reconciliation

**Date:** 2026-12-31  
**Repository:** `Great2008/CCGM`  
**Branch:** `blueprint/ccg-world-foundation`  
**Production project:** CCG World Supabase (`gxetxqlzuipiymdmibpt`)  
**Production access:** read-only catalog and function-definition queries only

## Scope

This review compared the recovered Store SQL files 0006–0009 with the live function definitions, effective function ACLs, schema usage and Store RLS policy catalog. It did not execute application functions, inspect application rows, alter grants, or change schema objects.

## Paystack confirmation hardening discrepancy

The unmatched migration-ledger version is `store_paystack_confirmation_hardening`.

The recovered source files 0006 and 0007 already contain explicit privilege hardening:

- `store_private.confirm_paystack_payment(text,bigint,text,jsonb)`: revoke execution from `PUBLIC`, `anon`, and `authenticated`; grant execution only to `service_role`.
- `public.store_confirm_paystack_payment(text,bigint,text,jsonb)`: same restriction on the public gateway.

The live catalog currently reports exactly those effective ACLs. Both functions are owned by `postgres`; the private function is `SECURITY DEFINER`, while the public gateway is `SECURITY INVOKER`. Both have an empty/pinned search path. The live private routine body matches source file 0006, and the public gateway delegates to the private routine as expected.

**Conclusion:** the current live Paystack function definitions and execution ACLs are consistent with the security posture already encoded in files 0006/0007. This makes a permissions-only or duplicate hardening migration plausible, but it does **not** prove the exact SQL or full effects of the unmatched ledger entry. The exact migration remains unrecovered. Do not fabricate a replacement migration or map that ledger version to a numbered source file.

The private payment confirmation routine trusts its caller to supply provider-verified payment details. Source file 0006 explicitly documents that the webhook must verify the HMAC and call Paystack's verification endpoint before invoking the RPC. The database function itself does not verify a Paystack signature or call Paystack. The Edge Function/webhook trust boundary and service-role secret handling therefore remain a separate required review.

## Files 0008 and 0009: live code and grants

The six routines introduced by files 0008/0009 have live function bodies matching the recovered source after whitespace normalization:

| Routine | Live security mode | Effective execution grant |
|---|---|---|
| `store_private.claim_customer_orders()` | SECURITY DEFINER | authenticated |
| `public.store_claim_customer_orders()` | SECURITY INVOKER | authenticated |
| `store_private.search_store_entitlements(text)` | SECURITY DEFINER | authenticated |
| `public.store_search_entitlements(text)` | SECURITY INVOKER | authenticated |
| `store_private.process_store_entitlement(uuid,text,integer,text)` | SECURITY DEFINER | authenticated |
| `public.store_process_entitlement(uuid,text,integer,text)` | SECURITY INVOKER | authenticated |

All six functions are owned by `postgres` and pin `search_path` to empty. The `store_private` schema grants USAGE to `authenticated` and `service_role`, but not `anon`. The private routines revoke execution from `PUBLIC`/unauthenticated roles and grant only the intended authenticated or service role. The public wrappers similarly restrict execution to authenticated users where applicable.

### Security observations

1. **Guest-order claiming:** the function derives the target identity from `auth.uid()` and the email claim in `auth.jwt()`; it does not accept a caller-supplied email. However, the function itself does not independently test an email-verification claim. Its safety therefore depends on the Auth sign-in/confirmation configuration and the application's verified-email flow. Confirm that unconfirmed email identities cannot obtain an authenticated session usable for this RPC, or add a trusted verification check in a separately reviewed change.
2. **Entitlement search:** the routine requires an authenticated user and filters results through `store_private.can_moderate_product`; results are capped at 30 and expose customer/order details to moderators assigned to the relevant product. Confirm this data scope is intended and that moderator assignments are revoked promptly.
3. **Entitlement processing:** the routine checks the authenticated identity and product assignment before locking the entitlement row. It restricts collection to collection vouchers, admission/redeem to event tickets, validates quantities, and records verification logs. The row lock helps prevent concurrent double collection/redemption.
4. **Moderator suspension:** `can_moderate_product` checks active Store staff/assignment rows, but its moderator branch does not also test `profiles.suspended`. The Store staff branch of `is_staff` likewise does not consult the profile suspension flag. If suspension is intended to disable all Store moderation, this is a potential authorization gap requiring a separately tested fix.
5. **Search-path discipline:** the nine live `store_private` functions all have empty search paths. Their reviewed bodies use schema-qualified application references. This is a positive control, not a substitute for review of every caller and dependency.

## Store table grants and RLS

Catalog inspection reports RLS enabled on the five sensitive Store tables checked (`store_orders`, `store_payments`, `store_order_items`, `store_entitlements`, and `store_verification_logs`). The broader Store policy inventory shows customer ownership checks, staff checks, and product-assignment checks on private order/entitlement operations. Public read policies are limited to active catalogue categories, published products, and active variants.

The catalog also shows broad table-level SQL privileges for `anon` and `authenticated` across the 13 Store tables, while the RLS policies restrict row access. The private schema itself is not usable by `anon`, and the five sensitive tables checked have RLS enabled. This is not evidence of an immediate row-level exposure, but the broad grants are unnecessary surface area and should be reviewed against the application's direct table access. Any privilege tightening must preserve the actual client and service-role flows and be tested before adoption; no grants were changed in this review.

## Why clean-room replay is not yet run

The recovered SQL is still not a complete reproducible chain:

- The source archive contains 13 Store migrations, while the live ledger has 12 Store entries.
- The exact SQL for `store_paystack_confirmation_hardening` remains unavailable.
- Files 0008/0009 have no matching ledger versions even though their function definitions and effective grants are present live.
- The Store migrations depend on the pre-existing CCG schema, roles, extensions, storage setup and other Supabase-managed objects. The current schema-only artifact is a **post-Store current-state dump**, not a pre-Store baseline.
- This execution environment has no PostgreSQL client, Supabase CLI, Docker or Podman available for a local clean-room stack.

A replay now would either duplicate existing Store objects or falsely assume a pre-Store schema. No partial or fabricated replay was attempted. A disposable Supabase branch/project can be considered only after the complete baseline and exact migration history are available; it must not be the production project.

## Next gates

1. Recover the exact hardening migration from a historical branch, deployment artifact, SQL editor history, or trusted backup; otherwise retain it as an explicit unresolved ledger item.
2. Confirm Auth email-confirmation behavior and the actual client/webhook callers for the six routines.
3. Review suspension semantics for Store moderators and test role revocation.
4. Reconcile table-level grants with app usage and the RLS policies.
5. Recover the pre-Store schema baseline and managed dependencies.
6. Replay a complete, verified chain in an isolated clean database and compare object definitions, ACLs, policies, triggers, indexes and extensions with the recovered current-state dump.
7. Only then propose a canonical migration layout. Do not edit production schema or migration history as part of this work.

**Production impact:** none. All production operations in this review were read-only catalog/function-definition queries. No application rows, Auth users, payment data, storage objects, secrets, schema objects, grants, or migration ledger entries were changed.

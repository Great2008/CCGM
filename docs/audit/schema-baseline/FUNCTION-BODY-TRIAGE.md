# Function-body triage from recovered schema dump

**Date:** 2026-12-31  
**Source:** restricted schema-only recovery artifact, inspected locally  
**Scope:** static triage of function headers and bodies; not a complete security audit  
**Production impact:** none

## Inventory confirmation

Parsing the recovered dump confirms:
- 54 functions in public
- 41 of those public functions are SECURITY DEFINER
- 9 additional functions in store_private, all declared SECURITY DEFINER

This matches the committed public function inventory and the separate count recorded in the recovery reconciliation report.

## Findings requiring focused review

### 1. Public SECURITY DEFINER helper with no pinned search_path

public.is_member() is declared SECURITY DEFINER, has no function-level search_path setting in the dump, and the inventory records execute permission for anon and authenticated.

Its body checks auth.uid() and reads profiles, so anonymous requests with no authenticated user should not satisfy its membership predicate. Nevertheless, the unpinned search path is a hardening issue for privileged code. Review the function's object references and effective role, then qualify object names and pin a safe search path in a separately tested migration.

### 2. Census and identity helpers

- public.census_find_user_by_email(text) reads auth.users by email and returns a user UUID. Its execute privileges are not granted to anon/authenticated in the captured inventory, and its search path includes public, auth. Confirm that only the intended trusted caller can execute it and that its result is not exposed through another RPC.
- public.census_role(), public.census_station(), public.census_district(), and public.census_mfa_ok() are privileged helper functions used by higher-level policies and RPCs. Review the complete call graph and grants together; isolated inspection is insufficient.
- Census approval, archive, transfer, export, dashboard and duplicate-search functions contain role/MFA checks in their bodies. Confirm every branch and row mutation is constrained to the intended district/station scope, not merely the broad role.

### 3. Trigger functions

The dump includes privileged trigger functions for profile updates, Auth user creation, email verification, census auditing and Chronicle article lifecycle. Trigger functions do not receive the same caller context as ordinary RPCs. Review their trigger attachment points, NEW/OLD handling, writable columns, and assumptions about Auth metadata. In particular, user-editable Auth metadata must not be treated as trusted authorization data.

### 4. Store payment internals

The nine store_private functions use an empty function search path (SET search_path TO ''), which is a defensible hardening pattern when all non-system objects are schema-qualified. Confirm this property throughout every body and any nested call.

The payment-confirmation implementation checks reference existence, amount, currency, reservation expiry, updates payment/order state, and creates receipts/entitlements. It does not independently authenticate a provider webhook in the internal function body. This may be intentional because the public gateway/Edge Function is responsible for verifying the provider response before calling it. Verify that trust boundary end-to-end: the internal routine must not be reachable by untrusted clients, and only a verified server-side caller may supply the payment result.

The checkout creation and reservation-expiry routines mutate stock, orders and payments. Review idempotency under concurrent requests, row locks, expiry/payment races, and retry behaviour. The entitlement routine checks a signed-in caller and a product-moderator assignment before collecting or redeeming; verify assignment scoping and concurrency under simultaneous scans.

## Static-analysis limits

This review used function definitions and the committed execute/search-path inventory. It did not execute privileged functions, inspect production data, test JWT contexts, enumerate every nested dependency, or prove the absence of injection and authorization flaws. A text match for auth.uid() or a role helper is not proof that a function is safe.

No function body has been committed to Git. No grants, policies, functions, or production objects have been modified. The findings above are triage items for isolated tests and peer review, not a declaration that any function is exploitable or fully secure.

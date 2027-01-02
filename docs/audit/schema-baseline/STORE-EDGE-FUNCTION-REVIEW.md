# Store Edge Function and authorization-path review

**Date:** 2026-12-31  
**Project:** CCG World Supabase (`gxetxqlzuipiymdmibpt`)  
**Method:** Read-only retrieval of deployed Edge Function source and database function/catalog metadata. No requests were sent to payment providers; no functions were invoked; no secrets or application rows were read.

## Deployed Store functions reviewed

| Edge Function | Deployed version | JWT gateway verification |
|---|---:|---|
| `store-checkout` | 6 | Disabled |
| `store-payment-verify` | 4 | Disabled |
| `store-paystack-webhook` | 4 | Disabled |

JWT verification is disabled for these endpoints. This is consistent with guest checkout and provider webhooks, but it means endpoint-level protections must be implemented in the function itself. CORS is a browser policy, not authentication or abuse prevention.

## Payment confirmation trust boundary

### `store-paystack-webhook`

Positive controls confirmed in deployed source:

- Accepts POST only.
- Reads the raw request body and validates the `x-paystack-signature` using HMAC-SHA512.
- Uses a constant-time comparison for the hexadecimal signature.
- Processes only `charge.success`; other event types are acknowledged and ignored.
- Validates reference, positive integer amount and NGN currency.
- Independently calls Paystack's transaction verification API.
- Requires successful provider verification and exact match of reference, amount and currency before calling the database RPC.
- Calls the restricted RPC using the server-side service-role key.
- Does not expose the service-role key or Paystack secret in the response.

This establishes a credible signature + provider-verification path for the webhook, subject to secret configuration and operational monitoring.

### `store-payment-verify`

Positive controls:

- Accepts POST only and validates the payment reference format.
- Independently queries Paystack's transaction verification endpoint.
- Requires a successful response, matching reference, successful transaction status, NGN currency and a safe integer amount.
- Calls the same restricted database RPC using the server-side service-role key.
- The database routine independently checks that the supplied amount and currency match the stored payment record and handles repeat success idempotently.

This endpoint is intentionally callable without a user JWT so a guest can return from the Paystack checkout flow. The high-entropy payment reference is the lookup key; it should not be treated as a general authentication credential.

### `store-checkout`

Positive controls:

- Accepts POST only.
- Requires a 16–128 character idempotency key.
- Creates the order through the restricted service-role RPC.
- Uses server-side Paystack credentials to initialize payment.
- Persists the provider authorization URL and initialization details using the service role.
- Does not accept a client-supplied amount as authoritative; the database checkout routine calculates the amount from published product data.

Risk controls still needed:

1. **Abuse/rate limiting:** all three endpoints have `verify_jwt=false`. CORS allow-lists do not stop direct HTTP clients. Apply edge-level rate limiting and abuse monitoring to checkout and payment verification, with safe per-IP/per-reference limits and no leakage of payment/customer details.
2. **Idempotency concurrency:** the live catalog confirms a partial unique index, `store_orders_idempotency_key_uidx`, on non-null `idempotency_key`. This protects against concurrent duplicate order creation even if two requests pass the initial lookup simultaneously. Still test the race and define how the Edge Function handles a unique-violation response (e.g. fetch and return the already-created order safely).
3. **Failed initialization:** if Paystack initialization fails after the order and stock reservation are created, the function returns an error but does not itself cancel the order or release stock. The reservation expiry mechanism is the recovery path; test and monitor this case.
4. **Webhook replay/retry:** the database confirmation routine is idempotent for an already-successful payment. Verify duplicate webhook delivery, out-of-order delivery and concurrent browser-return/webhook calls in an isolated test environment.
5. **Logging:** ensure provider responses and errors do not contain sensitive customer data or credentials. Existing code logs error objects from provider/database calls; review actual deployed log redaction and retention.

## Database RPC boundary

The private payment confirmation function and public RPC gateway are both restricted to `service_role` execution in the live database. The public gateway is SECURITY INVOKER and delegates to the private SECURITY DEFINER routine. The private routine pins its search path to empty. This is consistent with the Edge Functions being the only intended caller path.

The six customer-claim and moderator-verification routines from recovered migration files 0008/0009 have authenticated-only execution grants and matching live function bodies. Their callers were not found by the GitHub code search performed in the CCGM default branch; deployed frontend caller locations remain to be verified from the Store frontend repository/branch.

## Remaining configuration questions

The deployed project metadata API does not expose the Auth email-confirmation setting in the read-only project summary available here. The Auth configuration therefore remains unverified. Do not infer confirmation behaviour from the database functions alone. Confirm in Supabase Dashboard → Authentication → Providers → Email that email confirmations are enabled, and test that an unconfirmed account cannot obtain an authenticated session that can invoke `store_claim_customer_orders`.

No secrets were requested or displayed. Do not paste any Paystack secret or service-role key into chat.

## Result

The deployed payment trust boundary is stronger than the database function alone: both the browser-return verifier and webhook independently verify the transaction with Paystack before calling the service-role-only RPC; the webhook additionally validates Paystack's HMAC signature.

The main remaining operational weakness is that guest-facing endpoints are intentionally public at the gateway and have no visible application-level rate limiter in the reviewed source. Add rate limiting/abuse monitoring and test idempotency/expiry/retry behaviour before treating Store checkout as fully hardened.

**Production impact:** none. This review only retrieved deployed function source and queried catalog metadata. No function was invoked, redeployed, edited, or reconfigured.

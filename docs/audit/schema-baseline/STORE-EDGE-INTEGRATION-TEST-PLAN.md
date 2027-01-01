# Store Edge Function integration test plan

**Status:** test design prepared; not executed. **Environment:** disposable Supabase project/local stack plus Paystack test mode only. Never point these tests at production or use live payment references.

## Source inventory (read-only snapshot, 2027-01-01)

- store-checkout deployed version 6; verify_jwt=false.
- store-payment-verify deployed version 4; verify_jwt=false.
- store-paystack-webhook deployed version 4; verify_jwt=false.

The three function sources were retrieved from Supabase for review, but are not present in this repository's tracked supabase/functions tree. The Git repository currently contains only send-push under that path. Therefore these tests must not be represented as runnable until the exact reviewed function source is added to the application repository and its dependency seams are made testable. No deployed function was edited or redeployed.

## Required test architecture

Refactor each function into an exported handleRequest(req, deps) (or equivalent) and keep Deno.serve(req => handleRequest(req, realDeps)) as the only runtime binding. Inject:
- Paystack transaction initialize/verify adapter;
- Supabase RPC and payment-row persistence adapter;
- structured logger;
- rate-limit decision adapter (when implemented).

Deno tests must use deterministic fake adapters. An additional end-to-end suite may use a dedicated disposable Supabase project and Paystack test-mode credentials stored only in CI secrets. It must never use production project URL, service-role key, or live Paystack credentials.

## Checkout (store-checkout)

1. OPTIONS returns CORS preflight without provider/database calls.
2. Non-POST returns 405; disallowed Origin returns 403.
3. Missing secrets returns 503 without calling dependencies.
4. Invalid JSON and idempotency keys outside 16–128 chars return 400.
5. Same idempotency key + existing authorization URL returns that URL without a second Paystack initialize call.
6. Sixteen concurrent identical checkout requests resolve to the same order/payment identity; database records one order/payment and reserves inventory once.
7. Paystack initialization timeout, non-2xx and malformed response return a safe 502; reservation remains recoverable by expiry and the message does not claim payment started.
8. Initialization succeeds but persistence PATCH fails: return safe 502; test reconciliation/expiry behaviour and ensure retry does not initialize a second transaction unexpectedly.
9. Provider/network exceptions return generic 500 without leaking credentials or full provider payloads.

## Browser return (store-payment-verify)

1. Method, Origin, JSON and payment-reference validation.
2. Provider timeout/non-2xx/malformed response returns safe 502 and does not call confirmation RPC.
3. Pending/failed Paystack status returns verified:false and does not call confirmation RPC.
4. Wrong reference, currency or unsafe/non-integer amount is rejected.
5. Successful provider verification calls restricted confirmation RPC exactly once with provider-derived reference/amount/currency.
6. RPC failure returns 409 reconciliation response without claiming payment success.
7. Repeated verification is safe and returns the same paid order result.

## Webhook (store-paystack-webhook)

1. Non-POST returns 405.
2. Missing/invalid HMAC-SHA512 signature returns 401; no provider or database calls.
3. Invalid JSON/transaction fields return 400.
4. Non-charge.success event is acknowledged and ignored.
5. Valid signature but provider verification mismatch/timeout does not call confirmation RPC.
6. Valid signed success event independently verifies with Paystack and calls confirmation RPC with provider-derived fields.
7. Duplicate webhook deliveries and concurrent webhook + browser-return confirmations converge to one paid order, one receipt and one entitlement per eligible order item.
8. RPC transient failure returns 5xx so Paystack can retry; retry succeeds idempotently.

## Cross-path and abuse cases

- Run webhook and browser-return success paths concurrently against the same synthetic payment reference.
- Replay a previously accepted webhook and verify no duplicate side effects.
- Deliver an out-of-order non-success event after success; it must not downgrade a paid order.
- Verify endpoint rate limits/abuse controls for checkout and browser verification. CORS is not a rate limiter.
- Assert logs redact authorization headers, Paystack secret, service-role key, customer email/phone, and full provider payloads.
- Assert every test uses synthetic customer addresses under .invalid, synthetic product/order IDs, and Paystack test-mode references.

## Release gates

1. Add exact function source to the application repository; preserve current deployed behaviour before refactoring.
2. Implement dependency injection and deterministic Deno tests.
3. Run local Edge Runtime tests against disposable database + mocked provider.
4. Run optional Paystack test-mode E2E suite in isolated CI only.
5. Review rate limiting and failure-recovery behaviour.
6. Do not deploy or apply any migration until a separate explicit approval.
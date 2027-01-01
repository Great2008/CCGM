#!/usr/bin/env bash
set -euo pipefail
: "${DB_URL:?DB_URL is required}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

checkout_sql="select store_private.create_checkout_order(
  '{\"customer\":{\"name\":\"Disposable Race\",\"email\":\"race@example.invalid\"},\"items\":[{\"product_id\":\"a1000000-0000-4000-8000-000000000001\",\"quantity\":1,\"fulfilment_method\":\"collection\"}]}',
  'ccg-disposable-race-2027-01-01-0001'
);"

run_checkout_batch() {
  local prefix="$1"
  local count="$2"
  for i in $(seq 1 "$count"); do
    (
      set +e
      psql "$DB_URL" --no-psqlrc --quiet --tuples-only --no-align --set ON_ERROR_STOP=1 -c "$checkout_sql" >"$tmp/$prefix-$i.out" 2>"$tmp/$prefix-$i.err"
      echo "$?" >"$tmp/$prefix-$i.exit"
    ) &
  done
  wait
}

# First run the recovered function unchanged. A duplicate-key failure is an
# expected reproduction of the race; any other error is unexpected.
run_checkout_batch baseline 16
baseline_failures=0
for i in $(seq 1 16); do
  if [ "$(cat "$tmp/baseline-$i.exit")" != "0" ]; then
    baseline_failures=$((baseline_failures+1))
    if ! grep -q 'duplicate key value violates unique constraint "store_orders_idempotency_key_uidx"' "$tmp/baseline-$i.err"; then
      echo "::error::Baseline checkout failed for an unexpected reason:"
      cat "$tmp/baseline-$i.err"
      exit 1
    fi
  fi
done
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $$
DECLARE v_orders integer; v_payments integer; v_stock integer;
BEGIN
 SELECT count(*) INTO v_orders FROM public.store_orders WHERE idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT count(*) INTO v_payments FROM public.store_payments p JOIN public.store_orders o ON o.id=p.order_id WHERE o.idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT quantity_available INTO v_stock FROM public.store_products WHERE id='a1000000-0000-4000-8000-000000000001';
 IF v_orders<>1 OR v_payments<>1 OR v_stock<>99 THEN RAISE EXCEPTION 'Baseline checkout invariant failed: orders %, payments %, stock %',v_orders,v_payments,v_stock; END IF;
END $$;
SQL
echo "BASELINE: 16 simultaneous same-key checkouts; $baseline_failures duplicate-key race failures; one order/payment and one stock reservation."

# Reset only the disposable fixture, then apply the candidate lock-protected
# function body. This SQL is a proposal, not an active production migration.
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DELETE FROM public.store_payments WHERE order_id IN (
 SELECT id FROM public.store_orders WHERE idempotency_key='ccg-disposable-race-2027-01-01-0001'
);
DELETE FROM public.store_orders WHERE idempotency_key='ccg-disposable-race-2027-01-01-0001';
UPDATE public.store_products SET quantity_available=100
WHERE id='a1000000-0000-4000-8000-000000000001';
SQL
psql "$DB_URL" --single-transaction --set ON_ERROR_STOP=1 \
  --file "docs/audit/schema-baseline/proposed-store-hardening/0014_store_checkout_idempotency_only.sql"

run_checkout_batch candidate 16
candidate_failures=0
for i in $(seq 1 16); do
  if [ "$(cat "$tmp/candidate-$i.exit")" != "0" ]; then
    candidate_failures=$((candidate_failures+1))
    echo "::error::Candidate concurrent checkout request $i failed:"
    cat "$tmp/candidate-$i.err"
  fi
done
if [ "$candidate_failures" -ne 0 ]; then
  echo "::error::$candidate_failures of 16 candidate same-key checkout requests failed."
  exit 1
fi
unique_results="$(for f in "$tmp"/candidate-*.out; do jq -S -c '{order_id,payment_id,payment_reference,amount,currency}' "$f"; done | sort -u | wc -l | tr -d ' ')"
if [ "$unique_results" != "1" ]; then
  echo "::error::Candidate checkout retries returned inconsistent order/payment identities."
  for f in "$tmp"/candidate-*.out; do jq -S -c '{order_id,payment_id,payment_reference,amount,currency}' "$f"; done
  exit 1
fi
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $$
DECLARE v_orders integer; v_payments integer; v_stock integer;
BEGIN
 SELECT count(*) INTO v_orders FROM public.store_orders WHERE idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT count(*) INTO v_payments FROM public.store_payments p JOIN public.store_orders o ON o.id=p.order_id WHERE o.idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT quantity_available INTO v_stock FROM public.store_products WHERE id='a1000000-0000-4000-8000-000000000001';
 IF v_orders<>1 OR v_payments<>1 OR v_stock<>99 THEN RAISE EXCEPTION 'Candidate checkout invariant failed: orders %, payments %, stock %',v_orders,v_payments,v_stock; END IF;
END $$;
SQL
echo "PASS: lock-protected candidate handled all 16 concurrent same-key retries with one order/payment and one stock reservation."

confirm_sql="select store_private.confirm_paystack_payment('CCG-PAY-DISPOSABLE-RETRY-0002',100000,'NGN','{\"event\":\"charge.success\",\"test\":true}'::jsonb);"
for i in $(seq 1 8); do
 (
  set +e
  psql "$DB_URL" --no-psqlrc --quiet --tuples-only --no-align --set ON_ERROR_STOP=1 -c "$confirm_sql" >"$tmp/confirm-$i.out" 2>"$tmp/confirm-$i.err"
  echo "$?" >"$tmp/confirm-$i.exit"
 ) &
done
wait
for i in $(seq 1 8); do
 if [ "$(cat "$tmp/confirm-$i.exit")" != "0" ]; then echo "::error::Concurrent confirmation failed:"; cat "$tmp/confirm-$i.err"; exit 1; fi
done
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $$
DECLARE v_receipts integer; v_entitlements integer; v_status text;
BEGIN
 SELECT count(*) INTO v_receipts FROM public.store_receipts WHERE order_id='b2000000-0000-4000-8000-000000000002';
 SELECT count(*) INTO v_entitlements FROM public.store_entitlements WHERE order_item_id='c3000000-0000-4000-8000-000000000002';
 SELECT payment_status INTO v_status FROM public.store_orders WHERE id='b2000000-0000-4000-8000-000000000002';
 IF v_receipts<>1 OR v_entitlements<>1 OR v_status<>'paid' THEN RAISE EXCEPTION 'Duplicate confirmation invariant failed: receipts %, entitlements %, status %',v_receipts,v_entitlements,v_status; END IF;
END $$;
SQL
echo "PASS: 8 concurrent confirmations produced one receipt and one ticket."

# Model the webhook and browser-return handlers racing to the same database
# confirmation RPC. Both entry points independently verify with Paystack, but
# converge here; the database must issue one receipt and one entitlement.
cross_entry_sql="$(cat <<'SQL'
select store_private.confirm_paystack_payment('CCG-PAY-DISPOSABLE-CROSS-ENTRY-0005',100000,'NGN','{"source":"cross-entry-race","test":true}'::jsonb);
SQL
)"
for i in 1 2; do
 (
  set +e
  psql "$DB_URL" --no-psqlrc --quiet --tuples-only --no-align --set ON_ERROR_STOP=1 -c "$cross_entry_sql" >"$tmp/cross-entry-$i.out" 2>"$tmp/cross-entry-$i.err"
  echo "$?" >"$tmp/cross-entry-$i.exit"
 ) &
done
wait
for i in 1 2; do
 if [ "$(cat "$tmp/cross-entry-$i.exit")" != "0" ]; then echo "::error::Webhook/browser-return confirmation race failed:"; cat "$tmp/cross-entry-$i.err"; exit 1; fi
done
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $
DECLARE v_receipts integer; v_entitlements integer; v_status text; v_payment_status text;
BEGIN
 SELECT count(*) INTO v_receipts FROM public.store_receipts WHERE order_id='b2000000-0000-4000-8000-000000000005';
 SELECT count(*) INTO v_entitlements FROM public.store_entitlements WHERE order_item_id='c3000000-0000-4000-8000-000000000005';
 SELECT payment_status INTO v_status FROM public.store_orders WHERE id='b2000000-0000-4000-8000-000000000005';
 SELECT status INTO v_payment_status FROM public.store_payments WHERE id='d4000000-0000-4000-8000-000000000005';
 IF v_receipts<>1 OR v_entitlements<>1 OR v_status<>'paid' OR v_payment_status<>'success' THEN
   RAISE EXCEPTION 'Cross-entry confirmation invariant failed: receipts %, entitlements %, order %, payment %',v_receipts,v_entitlements,v_status,v_payment_status;
 END IF;
END $$;
SQL
echo "PASS: simultaneous webhook/browser-return confirmation calls converged on one paid order, receipt and entitlement."

for i in $(seq 1 4); do
 (
  set +e
  psql "$DB_URL" --no-psqlrc --quiet --tuples-only --no-align --set ON_ERROR_STOP=1 -c "select store_private.expire_checkout_reservations();" >"$tmp/expire-$i.out" 2>"$tmp/expire-$i.err"
  echo "$?" >"$tmp/expire-$i.exit"
 ) &
done
wait
for i in $(seq 1 4); do
 if [ "$(cat "$tmp/expire-$i.exit")" != "0" ]; then echo "::error::Expiry worker failed:"; cat "$tmp/expire-$i.err"; exit 1; fi
done
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $$
DECLARE v_stock integer; v_expired_status text; v_paid_status text; v_paid_stock integer; v_failed integer;
BEGIN
 SELECT quantity_available INTO v_stock FROM public.store_products WHERE id='a1000000-0000-4000-8000-000000000003';
 SELECT payment_status INTO v_expired_status FROM public.store_orders WHERE id='b2000000-0000-4000-8000-000000000003';
 SELECT payment_status INTO v_paid_status FROM public.store_orders WHERE id='b2000000-0000-4000-8000-000000000004';
 SELECT quantity_available INTO v_paid_stock FROM public.store_products WHERE id='a1000000-0000-4000-8000-000000000004';
 SELECT count(*) INTO v_failed FROM public.store_payments WHERE order_id='b2000000-0000-4000-8000-000000000003' AND status='failed';
 IF v_stock<>7 OR v_expired_status<>'cancelled' OR v_failed<>1 THEN RAISE EXCEPTION 'Expiry invariant failed: stock %, order %, failed payments %',v_stock,v_expired_status,v_failed; END IF;
 IF v_paid_status<>'paid' OR v_paid_stock<>5 THEN RAISE EXCEPTION 'Expiry changed paid order: status %, stock %',v_paid_status,v_paid_stock; END IF;
END $$;
SQL
echo "PASS: concurrent expiry workers released stock once and left paid orders untouched."

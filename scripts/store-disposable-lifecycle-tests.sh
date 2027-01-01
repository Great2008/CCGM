#!/usr/bin/env bash
set -euo pipefail
: "${DB_URL:?DB_URL is required}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

checkout_sql="select store_private.create_checkout_order(
  '{\"customer\":{\"name\":\"Disposable Race\",\"email\":\"race@example.invalid\"},\"items\":[{\"product_id\":\"a1000000-0000-4000-8000-000000000001\",\"quantity\":1,\"fulfilment_method\":\"collection\"}]}',
  'ccg-disposable-race-2027-01-01-0001'
);"
for i in $(seq 1 16); do
  (
    set +e
    psql "$DB_URL" --no-psqlrc --quiet --tuples-only --no-align --set ON_ERROR_STOP=1 -c "$checkout_sql" >"$tmp/checkout-$i.out" 2>"$tmp/checkout-$i.err"
    echo "$?" >"$tmp/checkout-$i.exit"
  ) &
done
wait
failures=0
for i in $(seq 1 16); do
  if [ "$(cat "$tmp/checkout-$i.exit")" != "0" ]; then
    failures=$((failures+1))
    echo "::error::Concurrent checkout request $i failed:"
    cat "$tmp/checkout-$i.err"
  fi
done
if [ "$failures" -ne 0 ]; then
  echo "::error::$failures of 16 same-key concurrent checkout requests failed."
  exit 1
fi
unique_results="$(for f in "$tmp"/checkout-*.out; do jq -S -c '{order_id,payment_id,payment_reference,amount,currency}' "$f"; done | sort -u | wc -l | tr -d ' ')"
if [ "$unique_results" != "1" ]; then
  echo "::error::Concurrent checkout retries returned inconsistent order/payment identities."
  for f in "$tmp"/checkout-*.out; do jq -S -c '{order_id,payment_id,payment_reference,amount,currency}' "$f"; done
  exit 1
fi
psql "$DB_URL" --no-psqlrc --set ON_ERROR_STOP=1 <<'SQL'
DO $$
DECLARE v_orders integer; v_payments integer; v_stock integer;
BEGIN
 SELECT count(*) INTO v_orders FROM public.store_orders WHERE idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT count(*) INTO v_payments FROM public.store_payments p JOIN public.store_orders o ON o.id=p.order_id WHERE o.idempotency_key='ccg-disposable-race-2027-01-01-0001';
 SELECT quantity_available INTO v_stock FROM public.store_products WHERE id='a1000000-0000-4000-8000-000000000001';
 IF v_orders<>1 OR v_payments<>1 OR v_stock<>99 THEN RAISE EXCEPTION 'Checkout race invariant failed: orders %, payments %, stock %',v_orders,v_payments,v_stock; END IF;
END $$;
SQL
echo "PASS: 16 concurrent same-key checkouts returned one order/payment and reserved stock once."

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

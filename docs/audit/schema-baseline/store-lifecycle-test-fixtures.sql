-- Disposable-only fixtures. Never run against production.
\set ON_ERROR_STOP on
insert into public.store_products (id,category,listing_type,name,slug,status,payment_required,price,quantity_available,unlimited_stock,fulfilment_options) values
('a1000000-0000-4000-8000-000000000001','publications','physical','Concurrency Test Item','disposable-concurrency-test-item','published',true,1000,100,false,array['collection']),
('a1000000-0000-4000-8000-000000000002','events','event','Payment Retry Test Event','disposable-payment-retry-test-event','published',true,1000,100,false,array['event_admission']),
('a1000000-0000-4000-8000-000000000003','publications','physical','Expiry Test Item','disposable-expiry-test-item','published',true,1000,5,false,array['collection']),
('a1000000-0000-4000-8000-000000000004','publications','physical','Paid Reservation Guard','disposable-paid-reservation-guard','published',true,1000,5,false,array['collection'])
on conflict(id) do nothing;

insert into public.store_orders(id,order_reference,customer_name,customer_email,currency,subtotal,total_amount,amount_paid,balance_due,payment_status,fulfilment_status,reservation_expires_at) values
('b2000000-0000-4000-8000-000000000002','CCG-TEST-PAYMENT-RETRY','Disposable Test','test-payment@example.invalid','NGN',1000,1000,0,1000,'pending','pending',now()+interval '30 minutes'),
('b2000000-0000-4000-8000-000000000003','CCG-TEST-EXPIRY','Disposable Test','test-expiry@example.invalid','NGN',2000,2000,0,2000,'pending','pending',now()-interval '10 minutes'),
('b2000000-0000-4000-8000-000000000004','CCG-TEST-PAID-GUARD','Disposable Test','test-paid@example.invalid','NGN',1000,1000,1000,0,'paid','processing',now()-interval '10 minutes'),
('b2000000-0000-4000-8000-000000000005','CCG-TEST-CROSS-ENTRY','Disposable Test','test-cross-entry@example.invalid','NGN',1000,1000,0,1000,'pending','pending',now()+interval '30 minutes')
on conflict(id) do nothing;

insert into public.store_order_items(id,order_id,product_id,item_name_snapshot,unit_price,quantity,line_total,entitlement_split,fulfilment_method,attendee_names) values
('c3000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002','a1000000-0000-4000-8000-000000000002','Payment Retry Test Event',1000,1,1000,'{}','event_admission','[]'),
('c3000000-0000-4000-8000-000000000003','b2000000-0000-4000-8000-000000000003','a1000000-0000-4000-8000-000000000003','Expiry Test Item',1000,2,2000,'{2}','collection','[]'),
('c3000000-0000-4000-8000-000000000004','b2000000-0000-4000-8000-000000000004','a1000000-0000-4000-8000-000000000004','Paid Reservation Guard',1000,1,1000,'{1}','collection','[]'),
('c3000000-0000-4000-8000-000000000005','b2000000-0000-4000-8000-000000000005','a1000000-0000-4000-8000-000000000002','Cross Entry Payment Test',1000,1,1000,'{}','event_admission','[]')
on conflict(id) do nothing;

insert into public.store_payments(id,order_id,payment_reference,amount,currency,payment_kind,status) values
('d4000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002','CCG-PAY-DISPOSABLE-RETRY-0002',1000,'NGN','full','initiated'),
('d4000000-0000-4000-8000-000000000003','b2000000-0000-4000-8000-000000000003','CCG-PAY-DISPOSABLE-EXPIRY-0003',2000,'NGN','full','initiated'),
('d4000000-0000-4000-8000-000000000004','b2000000-0000-4000-8000-000000000004','CCG-PAY-DISPOSABLE-PAID-0004',1000,'NGN','full','success'),
('d4000000-0000-4000-8000-000000000005','b2000000-0000-4000-8000-000000000005','CCG-PAY-DISPOSABLE-CROSS-ENTRY-0005',1000,'NGN','full','initiated')
on conflict(id) do nothing;

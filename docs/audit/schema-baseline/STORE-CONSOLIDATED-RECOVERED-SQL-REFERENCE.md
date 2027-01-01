# CCG World Store — consolidated recovered SQL reference

> **REFERENCE ONLY — NOT A DEPLOYMENT MIGRATION. DO NOT RUN THIS FILE AGAINST ANY DATABASE.**
>
> This document is a readable consolidation of the 13 recovered source migrations. The individual `.sql` files remain preserved byte-for-byte in `recovered-store-source/`. This Markdown wrapper deliberately keeps SQL inside fenced code blocks so it is not a runnable migration.
>
> **Production safety:** the live CCG World database already contains Store data and schema objects. Replaying these statements may fail, overwrite routines/policies, alter grants, or otherwise affect live behavior. Do not copy this document into `supabase/migrations/` or execute it as a batch. Any future database work must be a separately reviewed, additive, forward-only migration with a backup and isolated replay first.

## Reconciliation status

- 0001–0007 and 0010–0013 broadly correspond by purpose to entries already present in the live migration ledger.
- 0008 and 0009 have no corresponding ledger entries, although the reviewed live routine bodies match their recovered SQL after whitespace normalization. This is not proof that every migration side effect was applied.
- The live ledger contains an additional `store_paystack_confirmation_hardening` entry for which the exact original SQL has not been recovered. This consolidation does not recreate or guess it.
- Therefore this is a source archive/reference, **not** a canonical replay script and **not** proof of a clean-room migration sequence.

## Source files

### 0001_store_foundation.sql

- Recovered source blob: `8e0b11105bc26b3a44045da06611318b7974361d`

```sql
-- CCG WORLD Store foundation
-- Apply to the existing CCG WORLD Supabase project after reviewing the migration.
create extension if not exists pgcrypto;

create table if not exists public.store_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.store_products (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('apps','publications','events','resources')),
  listing_type text not null check (listing_type in ('app','physical','digital','event')),
  name text not null,
  slug text not null unique,
  image_url text,
  description text,
  short_description text,
  status text not null default 'draft' check (status in ('draft','published','archived','sold_out')),
  is_featured boolean not null default false,
  payment_required boolean not null default false,
  price numeric(12,2) not null default 0 check (price >= 0),
  sales_mode text not null default 'regular' check (sales_mode in ('regular','presale')),
  presale_opens_at timestamptz,
  presale_closes_at timestamptz,
  available_from timestamptz,
  quantity_available integer check (quantity_available is null or quantity_available >= 0),
  unlimited_stock boolean not null default false,
  max_per_order integer check (max_per_order is null or max_per_order > 0),
  deposit_mode text check (deposit_mode in ('fixed','percentage')),
  deposit_value numeric(12,2) check (deposit_value is null or deposit_value > 0),
  fulfilment_options text[] not null default '{}',
  destination_url text,
  platform text,
  event_starts_at timestamptz,
  event_ends_at timestamptz,
  venue text,
  attendee_names_allowed boolean not null default true,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint store_product_payment_price check (payment_required or price = 0),
  constraint store_deposit_requires_payment check (deposit_mode is null or payment_required)
);

create table if not exists public.store_product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.store_products(id) on delete cascade,
  name text not null,
  price numeric(12,2) not null default 0 check (price >= 0),
  quantity_available integer check (quantity_available is null or quantity_available >= 0),
  unlimited_stock boolean not null default false,
  max_per_order integer check (max_per_order is null or max_per_order > 0),
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.store_staff (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('super_admin','store_admin','moderator')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.store_moderator_assignments (
  id uuid primary key default gen_random_uuid(),
  moderator_id uuid not null references public.store_staff(user_id) on delete cascade,
  scope_type text not null check (scope_type in ('all','product','event')),
  product_id uuid references public.store_products(id) on delete cascade,
  collection_point text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint store_assignment_scope check (
    (scope_type = 'all' and product_id is null) or
    (scope_type in ('product','event') and product_id is not null)
  )
);

create table if not exists public.store_orders (
  id uuid primary key default gen_random_uuid(),
  order_reference text not null unique,
  customer_id uuid references auth.users(id) on delete set null,
  customer_name text not null,
  customer_email text not null,
  customer_phone text,
  currency text not null default 'NGN',
  subtotal numeric(12,2) not null default 0 check (subtotal >= 0),
  delivery_fee numeric(12,2) not null default 0 check (delivery_fee >= 0),
  total_amount numeric(12,2) not null default 0 check (total_amount >= 0),
  amount_paid numeric(12,2) not null default 0 check (amount_paid >= 0),
  balance_due numeric(12,2) not null default 0 check (balance_due >= 0),
  payment_status text not null default 'pending' check (payment_status in ('pending','deposit_paid','partially_paid','paid','refunded','cancelled')),
  fulfilment_method text check (fulfilment_method in ('collection','delivery','digital','event_admission')),
  fulfilment_status text not null default 'pending' check (fulfilment_status in ('pending','processing','partially_fulfilled','fulfilled','cancelled')),
  delivery_address jsonb,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.store_order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.store_orders(id) on delete cascade,
  product_id uuid not null references public.store_products(id),
  variant_id uuid references public.store_product_variants(id),
  item_name_snapshot text not null,
  unit_price numeric(12,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(12,2) not null check (line_total >= 0),
  entitlement_split integer[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.store_payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.store_orders(id) on delete restrict,
  payment_reference text not null unique,
  provider text not null default 'paystack',
  provider_reference text unique,
  amount numeric(12,2) not null check (amount > 0),
  currency text not null default 'NGN',
  payment_kind text not null check (payment_kind in ('full','deposit','balance','delivery_fee','refund')),
  status text not null default 'initiated' check (status in ('initiated','pending','success','failed','reversed')),
  verified_at timestamptz,
  provider_payload jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.store_receipts (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.store_orders(id) on delete restrict,
  receipt_number text not null unique,
  issued_at timestamptz not null default now(),
  receipt_data jsonb not null default '{}'::jsonb
);

create table if not exists public.store_entitlements (
  id uuid primary key default gen_random_uuid(),
  order_item_id uuid not null references public.store_order_items(id) on delete restrict,
  entitlement_number text not null unique,
  entitlement_type text not null check (entitlement_type in ('event_ticket','collection_voucher','digital_access')),
  quantity_covered integer not null default 1 check (quantity_covered > 0),
  holder_name text,
  holder_email text,
  status text not null default 'valid' check (status in ('payment_pending','valid','partially_collected','collected','redeemed','cancelled','refunded')),
  remaining_quantity integer not null check (remaining_quantity >= 0),
  qr_token_hash text not null unique,
  issued_at timestamptz not null default now(),
  redeemed_at timestamptz,
  redeemed_by uuid references auth.users(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  constraint entitlement_remaining_lte check (remaining_quantity <= quantity_covered)
);

create table if not exists public.store_fulfilments (
  id uuid primary key default gen_random_uuid(),
  order_item_id uuid not null references public.store_order_items(id) on delete restrict,
  entitlement_id uuid references public.store_entitlements(id) on delete restrict,
  fulfilment_type text not null check (fulfilment_type in ('collection','delivery','event_admission','digital')),
  quantity integer not null default 1 check (quantity > 0),
  status text not null default 'pending' check (status in ('pending','collected','delivered','redeemed','cancelled')),
  collection_point text,
  tracking_reference text,
  completed_by uuid references auth.users(id) on delete set null,
  completed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.store_verification_logs (
  id uuid primary key default gen_random_uuid(),
  entitlement_id uuid references public.store_entitlements(id) on delete set null,
  moderator_id uuid references auth.users(id) on delete set null,
  action text not null check (action in ('lookup','verified','collected','redeemed','delivery_confirmed','reversed')),
  quantity integer,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.store_inventory_logs (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.store_products(id) on delete cascade,
  variant_id uuid references public.store_product_variants(id) on delete cascade,
  change_amount integer not null,
  reason text not null,
  reference_id uuid,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists store_products_public_idx on public.store_products(status, category, created_at desc);
create index if not exists store_orders_email_idx on public.store_orders(lower(customer_email), created_at desc);
create index if not exists store_orders_customer_idx on public.store_orders(customer_id, created_at desc);
create index if not exists store_order_items_order_idx on public.store_order_items(order_id);
create index if not exists store_payments_order_idx on public.store_payments(order_id, created_at desc);
create index if not exists store_entitlements_order_item_idx on public.store_entitlements(order_item_id);
create index if not exists store_entitlements_status_idx on public.store_entitlements(status);
create index if not exists store_moderator_assignments_user_idx on public.store_moderator_assignments(moderator_id);

create schema if not exists store_private;
revoke all on schema store_private from public, anon;
grant usage on schema store_private to authenticated;

create or replace function store_private.is_staff(allowed_roles text[] default array['super_admin','store_admin'])
returns boolean language sql stable security definer set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.store_staff s
    where s.user_id = auth.uid() and s.is_active and s.role = any(allowed_roles)
  );
$$;

create or replace function store_private.can_moderate_product(target_product uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select auth.uid() is not null and (
    store_private.is_staff(array['super_admin','store_admin']) or exists (
      select 1
      from public.store_staff s
      join public.store_moderator_assignments a on a.moderator_id = s.user_id
      where s.user_id = auth.uid()
        and s.is_active and s.role = 'moderator'
        and (a.scope_type = 'all' or a.product_id = target_product)
    )
  );
$$;

create or replace function store_private.can_access_order(target_order uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select auth.uid() is not null and (
    store_private.is_staff() or exists (
      select 1 from public.store_order_items oi
      where oi.order_id = target_order
        and store_private.can_moderate_product(oi.product_id)
    )
  );
$$;

revoke all on function store_private.is_staff(text[]) from public, anon;
revoke all on function store_private.can_moderate_product(uuid) from public, anon;
revoke all on function store_private.can_access_order(uuid) from public, anon;
grant execute on function store_private.is_staff(text[]) to authenticated;
grant execute on function store_private.can_moderate_product(uuid) to authenticated;
grant execute on function store_private.can_access_order(uuid) to authenticated;

alter table public.store_categories enable row level security;
alter table public.store_products enable row level security;
alter table public.store_product_variants enable row level security;
alter table public.store_staff enable row level security;
alter table public.store_moderator_assignments enable row level security;
alter table public.store_orders enable row level security;
alter table public.store_order_items enable row level security;
alter table public.store_payments enable row level security;
alter table public.store_receipts enable row level security;
alter table public.store_entitlements enable row level security;
alter table public.store_fulfilments enable row level security;
alter table public.store_verification_logs enable row level security;
alter table public.store_inventory_logs enable row level security;

create policy "Public reads active categories" on public.store_categories for select to anon, authenticated using (is_active);
create policy "Staff manages categories" on public.store_categories for all to authenticated using (store_private.is_staff()) with check (store_private.is_staff());
create policy "Public reads published products" on public.store_products for select to anon, authenticated using (status = 'published');
create policy "Staff manages products" on public.store_products for all to authenticated using (store_private.is_staff()) with check (store_private.is_staff());
create policy "Public reads active variants" on public.store_product_variants for select to anon, authenticated using (is_active and exists (select 1 from public.store_products p where p.id = product_id and p.status = 'published'));
create policy "Staff manages variants" on public.store_product_variants for all to authenticated using (store_private.is_staff()) with check (store_private.is_staff());
create policy "Staff reads staff roster" on public.store_staff for select to authenticated using (user_id = auth.uid() or store_private.is_staff());
create policy "Super admins manage staff" on public.store_staff for all to authenticated using (store_private.is_staff(array['super_admin'])) with check (store_private.is_staff(array['super_admin']));
create policy "Staff manages assignments" on public.store_moderator_assignments for all to authenticated using (store_private.is_staff()) with check (store_private.is_staff());
create policy "Customers read own orders" on public.store_orders for select to authenticated using (customer_id = auth.uid());
create policy "Staff and assigned moderators read orders" on public.store_orders for select to authenticated using (store_private.can_access_order(id));
create policy "Staff reads order items" on public.store_order_items for select to authenticated using (
  store_private.is_staff() or exists (select 1 from public.store_orders o where o.id = order_id and o.customer_id = auth.uid())
  or store_private.can_moderate_product(product_id)
);
create policy "Customers read own payments" on public.store_payments for select to authenticated using (exists (select 1 from public.store_orders o where o.id = order_id and o.customer_id = auth.uid()));
create policy "Staff reads payments" on public.store_payments for select to authenticated using (store_private.is_staff());
create policy "Customers read own receipts" on public.store_receipts for select to authenticated using (exists (select 1 from public.store_orders o where o.id = order_id and o.customer_id = auth.uid()));
create policy "Staff reads receipts" on public.store_receipts for select to authenticated using (store_private.is_staff());
create policy "Customers read own entitlements" on public.store_entitlements for select to authenticated using (
  exists (select 1 from public.store_order_items oi join public.store_orders o on o.id = oi.order_id where oi.id = order_item_id and o.customer_id = auth.uid())
);
create policy "Staff and assigned moderators read entitlements" on public.store_entitlements for select to authenticated using (
  store_private.is_staff() or exists (
    select 1 from public.store_order_items oi
    where oi.id = order_item_id and store_private.can_moderate_product(oi.product_id)
  )
);
create policy "Staff and assigned moderators read fulfilments" on public.store_fulfilments for select to authenticated using (
  store_private.is_staff() or exists (
    select 1 from public.store_order_items oi
    where oi.id = order_item_id and store_private.can_moderate_product(oi.product_id)
  )
);
create policy "Staff and assigned moderators read verification logs" on public.store_verification_logs for select to authenticated using (
  store_private.is_staff() or (moderator_id = auth.uid())
);
create policy "Staff reads inventory logs" on public.store_inventory_logs for select to authenticated using (store_private.is_staff());

-- No client-side INSERT/UPDATE/DELETE policies are intentionally granted for
-- orders, payments, receipts, entitlements, fulfilments or inventory.
-- Trusted Edge Functions using the service role must perform these operations
-- after validating prices, stock, Paystack signatures and idempotency keys.
```

### 0002_store_existing_ccg_roles.sql

- Recovered source blob: `819a7032d6de1991143d754c38cd322987500799`

```sql
-- Reuse the established CCG WORLD profile roles for Store administration.
-- Existing admin/super_admin users do not need duplicate Store accounts.
create or replace function store_private.is_staff(allowed_roles text[] default array['super_admin','store_admin'])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and (
    exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and coalesce(p.suspended, false) = false
        and (
          (p.role = 'super_admin' and 'super_admin' = any(allowed_roles))
          or (p.role = 'admin' and 'store_admin' = any(allowed_roles))
        )
    )
    or exists (
      select 1
      from public.store_staff s
      where s.user_id = auth.uid()
        and s.is_active
        and s.role = any(allowed_roles)
    )
  );
$$;

revoke all on function store_private.is_staff(text[]) from public, anon;
grant execute on function store_private.is_staff(text[]) to authenticated;
```

### 0003_store_secure_checkout.sql

- Recovered source blob: `db6c1f461d3e9803af08f0e84445cf3396d77de1`

```sql
-- Secure guest checkout foundation: idempotency, expiring stock reservations and
-- server-side order creation. Paystack secrets are never stored in this migration.

alter table public.store_orders
  add column if not exists idempotency_key text,
  add column if not exists reservation_expires_at timestamptz;
create unique index if not exists store_orders_idempotency_key_uidx
  on public.store_orders(idempotency_key) where idempotency_key is not null;

alter table public.store_order_items
  add column if not exists fulfilment_method text,
  add column if not exists delivery_address jsonb,
  add column if not exists attendee_names jsonb not null default '[]'::jsonb,
  add column if not exists item_notes text;

create or replace function store_private.create_checkout_order(p_payload jsonb, p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_customer jsonb := coalesce(p_payload->'customer', '{}'::jsonb);
  v_items jsonb := p_payload->'items';
  v_item jsonb;
  v_product public.store_products%rowtype;
  v_order_id uuid;
  v_order_reference text;
  v_payment_reference text;
  v_payment_id uuid;
  v_name text;
  v_email text;
  v_phone text;
  v_subtotal numeric(12,2) := 0;
  v_due numeric(12,2) := 0;
  v_line_total numeric(12,2);
  v_line_due numeric(12,2);
  v_qty integer;
  v_fulfilment text;
  v_address jsonb;
  v_split integer[];
  v_attendees jsonb;
  v_has_deposit boolean := false;
  v_existing jsonb;
begin
  if p_idempotency_key is null or length(p_idempotency_key) < 16 or length(p_idempotency_key) > 128 then
    raise exception 'A valid checkout idempotency key is required';
  end if;
  select jsonb_build_object('order_id',o.id,'order_reference',o.order_reference,'payment_id',pay.id,
    'payment_reference',pay.payment_reference,'amount',pay.amount,'currency',pay.currency,
    'authorization_url',pay.provider_payload->>'authorization_url')
  into v_existing from public.store_orders o join public.store_payments pay on pay.order_id=o.id
  where o.idempotency_key=p_idempotency_key order by pay.created_at desc limit 1;
  if v_existing is not null then return v_existing; end if;

  if jsonb_typeof(v_items) <> 'array' or jsonb_array_length(v_items)<1 or jsonb_array_length(v_items)>20 then
    raise exception 'Your basket is empty or contains too many different items';
  end if;
  v_name:=nullif(btrim(v_customer->>'name'),'');
  v_email:=lower(nullif(btrim(v_customer->>'email'),''));
  v_phone:=nullif(btrim(v_customer->>'phone'),'');
  if v_name is null or v_email is null or v_email !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' then
    raise exception 'Enter a valid customer name and email address';
  end if;
  if exists(select 1 from jsonb_array_elements(v_items) x group by x->>'product_id' having count(*)>1) then
    raise exception 'A product can only appear once in the basket';
  end if;

  -- Reserve stock while holding product row locks in a stable order.
  for v_item in select value from jsonb_array_elements(v_items) order by value->>'product_id' loop
    if coalesce(v_item->>'product_id','') !~* '^[0-9a-f-]{36}$' then raise exception 'Invalid product in basket'; end if;
    v_qty:=(v_item->>'quantity')::integer;
    if v_qty<1 or v_qty>100 then raise exception 'Invalid item quantity'; end if;
    select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid for update;
    if not found or v_product.status<>'published' or not v_product.payment_required then
      raise exception 'One of the selected items is no longer available for purchase';
    end if;
    if v_product.max_per_order is not null and v_qty>v_product.max_per_order then
      raise exception 'The quantity exceeds the order limit for %',v_product.name;
    end if;
    if v_product.sales_mode='presale' and (
      (v_product.presale_opens_at is not null and now()<v_product.presale_opens_at) or
      (v_product.presale_closes_at is not null and now()>v_product.presale_closes_at)) then
      raise exception 'Presale is not currently open for %',v_product.name;
    end if;
    if not v_product.unlimited_stock and v_product.quantity_available is not null then
      if v_product.quantity_available<v_qty then raise exception 'There is not enough stock available for %',v_product.name; end if;
      update public.store_products set quantity_available=quantity_available-v_qty,updated_at=now() where id=v_product.id;
    end if;
    v_line_total:=v_product.price*v_qty;
    v_subtotal:=v_subtotal+v_line_total;
    if v_product.deposit_mode='fixed' and v_product.deposit_value is not null then
      v_line_due:=least(v_product.price,v_product.deposit_value)*v_qty; v_has_deposit:=true;
    elsif v_product.deposit_mode='percentage' and v_product.deposit_value is not null then
      v_line_due:=round(v_product.price*v_product.deposit_value/100,2)*v_qty; v_has_deposit:=true;
    else v_line_due:=v_line_total; end if;
    v_due:=v_due+v_line_due;
  end loop;
  if v_due<=0 then raise exception 'The payment amount must be greater than zero'; end if;

  v_address:=coalesce(p_payload->'delivery_address','null'::jsonb);
  v_order_reference:='CCG-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  v_order_id:=gen_random_uuid();
  v_payment_reference:='CCG-PAY-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20));
  insert into public.store_orders(id,order_reference,customer_name,customer_email,customer_phone,
    subtotal,delivery_fee,total_amount,amount_paid,balance_due,payment_status,fulfilment_status,
    delivery_address,notes,idempotency_key,reservation_expires_at)
  values(v_order_id,v_order_reference,v_name,v_email,v_phone,v_subtotal,0,v_subtotal,0,v_subtotal,
    'pending','pending',v_address,nullif(p_payload->>'notes',''),p_idempotency_key,now()+interval '30 minutes');

  for v_item in select value from jsonb_array_elements(v_items) order by value->>'product_id' loop
    select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid;
    v_qty:=(v_item->>'quantity')::integer;
    v_line_total:=v_product.price*v_qty;
    v_fulfilment:=coalesce(nullif(v_item->>'fulfilment_method',''),case
      when v_product.category='events' then 'event_admission'
      when v_product.category in ('apps','resources') then 'digital' else 'collection' end);
    if v_product.category='publications' and not(v_fulfilment=any(v_product.fulfilment_options)) then
      raise exception 'Invalid fulfilment method for %',v_product.name;
    end if;
    if v_product.category='events' and v_fulfilment<>'event_admission' then raise exception 'Invalid event fulfilment method'; end if;
    if v_product.category in ('apps','resources') and v_fulfilment<>'digital' then raise exception 'Invalid digital fulfilment method'; end if;
    select coalesce(array_agg(x::integer),'{}'::integer[]) into v_split
      from jsonb_array_elements_text(coalesce(v_item->'voucher_split','[]'::jsonb)) x;
    if v_fulfilment='collection' then
      if cardinality(v_split)=0 then v_split:=array[v_qty]; end if;
      if exists(select 1 from unnest(v_split) n where n<1) or
        (select coalesce(sum(n),0) from unnest(v_split) n)<>v_qty then
        raise exception 'Collection voucher quantities must add up to the purchased quantity';
      end if;
    else v_split:='{}'::integer[]; end if;
    v_attendees:=coalesce(v_item->'attendee_names','[]'::jsonb);
    if jsonb_typeof(v_attendees)<>'array' then raise exception 'Invalid attendee names'; end if;
    if v_product.category='events' and jsonb_array_length(v_attendees)>v_qty then
      raise exception 'There are more attendee names than tickets';
    end if;
    insert into public.store_order_items(order_id,product_id,item_name_snapshot,unit_price,quantity,
      line_total,entitlement_split,fulfilment_method,delivery_address,attendee_names,item_notes)
    values(v_order_id,v_product.id,v_product.name,v_product.price,v_qty,v_line_total,v_split,v_fulfilment,
      case when v_fulfilment='delivery' then v_address else null end,v_attendees,nullif(v_item->>'notes',''));
  end loop;

  insert into public.store_payments(order_id,payment_reference,amount,currency,payment_kind,status)
  values(v_order_id,v_payment_reference,v_due,'NGN',
    case when v_has_deposit and v_due<v_subtotal then 'deposit' else 'full' end,'initiated')
  returning id into v_payment_id;
  return jsonb_build_object('order_id',v_order_id,'order_reference',v_order_reference,
    'payment_id',v_payment_id,'payment_reference',v_payment_reference,'amount',v_due,
    'currency','NGN','reservation_expires_at',now()+interval '30 minutes');
end;
$$;

revoke all on function store_private.create_checkout_order(jsonb,text) from public,anon,authenticated;
grant usage on schema store_private to service_role;
grant execute on function store_private.create_checkout_order(jsonb,text) to service_role;
```

### 0004_store_checkout_rpc_gateway.sql

- Recovered source blob: `180d20606c3d4c48f72281c13fbd6c1006d9bf16`

```sql
-- Expose a narrowly scoped PostgREST entry point for the private checkout RPC.
create or replace function public.store_create_checkout_order(p_payload jsonb, p_idempotency_key text)
returns jsonb
language sql
security invoker
set search_path = ''
as $$
  select store_private.create_checkout_order(p_payload, p_idempotency_key);
$$;
revoke all on function public.store_create_checkout_order(jsonb,text) from public, anon, authenticated;
grant execute on function public.store_create_checkout_order(jsonb,text) to service_role;
```

### 0005_store_checkout_reservation_expiry.sql

- Recovered source blob: `8d25d2c17675e1835dd0baa6da008fc947e51871`

```sql
-- Release stock for unpaid checkout orders after their reservation window.
create or replace function store_private.expire_checkout_reservations()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order record;
  v_item record;
  v_released integer := 0;
begin
  for v_order in
    select id
    from public.store_orders
    where payment_status = 'pending'
      and reservation_expires_at is not null
      and reservation_expires_at <= now()
    for update skip locked
  loop
    for v_item in
      select product_id, quantity
      from public.store_order_items
      where order_id = v_order.id
    loop
      update public.store_products
      set quantity_available = quantity_available + v_item.quantity,
          updated_at = now()
      where id = v_item.product_id
        and unlimited_stock = false
        and quantity_available is not null;
    end loop;

    update public.store_payments
    set status = 'failed'
    where order_id = v_order.id
      and status in ('initiated','pending');

    update public.store_orders
    set payment_status = 'cancelled',
        fulfilment_status = 'cancelled',
        updated_at = now()
    where id = v_order.id
      and payment_status = 'pending';

    v_released := v_released + 1;
  end loop;
  return v_released;
end;
$$;
revoke all on function store_private.expire_checkout_reservations() from public, anon, authenticated;
grant execute on function store_private.expire_checkout_reservations() to service_role;

-- Run cleanup every five minutes. This is idempotent if the migration is reapplied.
do $$
declare
  v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname = 'store-expire-checkout-reservations' limit 1;
  if v_job_id is not null then
    perform cron.unschedule(v_job_id);
  end if;
  perform cron.schedule(
    'store-expire-checkout-reservations',
    '*/5 * * * *',
    'select store_private.expire_checkout_reservations();'
  );
end;
$$;
```

### 0006_store_paystack_payment_confirmation.sql

- Recovered source blob: `74acf9cfe93df2cd38d766aabb475a685d16e86a`

```sql
-- Verify and apply Paystack payments atomically. The webhook performs HMAC
-- verification and calls Paystack's verify endpoint before invoking this RPC.
create or replace function store_private.confirm_paystack_payment(
  p_reference text, p_amount_kobo bigint, p_currency text, p_gateway_payload jsonb
) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_payment public.store_payments%rowtype;
  v_order public.store_orders%rowtype;
  v_item record;
  v_code text;
  v_receipt text;
  v_attendee text;
  v_idx integer;
  v_total_paid numeric(12,2);
  v_balance numeric(12,2);
  v_created integer := 0;
begin
  if p_reference is null or length(p_reference)<8 or p_amount_kobo<=0 or upper(coalesce(p_currency,''))<>'NGN' then
    raise exception 'Invalid verified payment details';
  end if;
  select * into v_payment from public.store_payments
    where payment_reference=p_reference or provider_reference=p_reference for update;
  if not found then raise exception 'Payment reference not found'; end if;
  select * into v_order from public.store_orders where id=v_payment.order_id for update;
  if not found then raise exception 'Order not found'; end if;
  if round(v_payment.amount*100)::bigint<>p_amount_kobo or v_payment.currency<>upper(p_currency) then
    raise exception 'Verified payment amount or currency does not match the order';
  end if;
  if v_payment.status='success' then
    return jsonb_build_object('ok',true,'already_processed',true,'order_id',v_order.id,
      'order_reference',v_order.order_reference,'payment_status',v_order.payment_status);
  end if;
  if v_order.payment_status='cancelled' or
    (v_order.reservation_expires_at is not null and v_order.reservation_expires_at<=now()) then
    raise exception 'This order reservation has expired; payment requires manual reconciliation';
  end if;

  update public.store_payments set status='success',verified_at=now(),
    provider_reference=coalesce(provider_reference,p_reference),
    provider_payload=coalesce(provider_payload,'{}'::jsonb)||jsonb_build_object('verified_transaction',p_gateway_payload)
    where id=v_payment.id;
  v_total_paid:=v_order.amount_paid+v_payment.amount;
  v_balance:=greatest(v_order.total_amount-v_total_paid,0);
  update public.store_orders set amount_paid=v_total_paid,balance_due=v_balance,
    payment_status=case when v_balance=0 then 'paid'
      when v_payment.payment_kind='deposit' then 'deposit_paid' else 'partially_paid' end,
    reservation_expires_at=null,
    fulfilment_status=case when v_balance=0 then 'processing' else fulfilment_status end,
    updated_at=now()
    where id=v_order.id;

  v_receipt:='CCG-RCP-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  insert into public.store_receipts(order_id,receipt_number,receipt_data)
  values(v_order.id,v_receipt,jsonb_build_object(
    'order_reference',v_order.order_reference,'customer_name',v_order.customer_name,
    'customer_email',v_order.customer_email,'currency',v_order.currency,
    'order_total',v_order.total_amount,'amount_paid',v_total_paid,'balance_due',v_balance,
    'payment_reference',p_reference,'payment_amount',v_payment.amount,'payment_kind',v_payment.payment_kind
  ))
  on conflict(order_id) do update set receipt_data=excluded.receipt_data,issued_at=now();
  select receipt_number into v_receipt from public.store_receipts where order_id=v_order.id;

  if v_balance=0 then
    for v_item in
      select oi.*,p.category,p.destination_url from public.store_order_items oi
      join public.store_products p on p.id=oi.product_id where oi.order_id=v_order.id
    loop
      if v_item.category='events' then
        for v_idx in 0..(v_item.quantity-1) loop
          v_code:='TKT-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
          v_attendee:=nullif(btrim(v_item.attendee_names->>v_idx),'');
          insert into public.store_entitlements(order_item_id,entitlement_number,entitlement_type,
            quantity_covered,holder_name,holder_email,status,remaining_quantity,qr_token_hash,metadata)
          values(v_item.id,v_code,'event_ticket',1,coalesce(v_attendee,v_order.customer_name),
            v_order.customer_email,'valid',1,encode(extensions.digest(v_code,'sha256'),'hex'),
            jsonb_build_object('order_reference',v_order.order_reference,'ticket_index',v_idx+1));
          v_created:=v_created+1;
        end loop;
      elsif v_item.fulfilment_method='collection' then
        foreach v_idx in array v_item.entitlement_split loop
          v_code:='COL-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
          insert into public.store_entitlements(order_item_id,entitlement_number,entitlement_type,
            quantity_covered,holder_name,holder_email,status,remaining_quantity,qr_token_hash,metadata)
          values(v_item.id,v_code,'collection_voucher',v_idx,v_order.customer_name,
            v_order.customer_email,'valid',v_idx,encode(extensions.digest(v_code,'sha256'),'hex'),
            jsonb_build_object('order_reference',v_order.order_reference));
          v_created:=v_created+1;
        end loop;
      elsif v_item.fulfilment_method='digital' then
        v_code:='DIG-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
        insert into public.store_entitlements(order_item_id,entitlement_number,entitlement_type,
          quantity_covered,holder_name,holder_email,status,remaining_quantity,qr_token_hash,metadata)
        values(v_item.id,v_code,'digital_access',v_item.quantity,v_order.customer_name,
          v_order.customer_email,'valid',v_item.quantity,encode(extensions.digest(v_code,'sha256'),'hex'),
          jsonb_build_object('order_reference',v_order.order_reference,'destination_url',v_item.destination_url));
        v_created:=v_created+1;
      end if;
    end loop;
  end if;

  return jsonb_build_object('ok',true,'already_processed',false,'order_id',v_order.id,
    'order_reference',v_order.order_reference,'payment_status',case when v_balance=0 then 'paid' else 'deposit_paid' end,
    'receipt_number',v_receipt,'entitlements_created',v_created,'balance_due',v_balance);
end;
$$;
revoke all on function store_private.confirm_paystack_payment(text,bigint,text,jsonb) from public,anon,authenticated;
grant execute on function store_private.confirm_paystack_payment(text,bigint,text,jsonb) to service_role;
```

### 0007_store_paystack_confirmation_gateway.sql

- Recovered source blob: `b04819b8fd9417ecf8efbf0c3e58721aa54b9d4a`

```sql
-- Public PostgREST gateway; only the service role may execute it.
create or replace function public.store_confirm_paystack_payment(
  p_reference text, p_amount_kobo bigint, p_currency text, p_gateway_payload jsonb
) returns jsonb language sql security invoker set search_path = ''
as $$
  select store_private.confirm_paystack_payment(p_reference,p_amount_kobo,p_currency,p_gateway_payload);
$$;
revoke all on function public.store_confirm_paystack_payment(text,bigint,text,jsonb) from public,anon,authenticated;
grant execute on function public.store_confirm_paystack_payment(text,bigint,text,jsonb) to service_role;
```

### 0008_store_customer_order_access.sql

- Recovered source blob: `ba5185b96663f2d23bb87e4204f634765c108ff3`

```sql
-- Let verified email-link customers claim their own guest checkout orders.
-- The email address comes from the authenticated JWT; clients cannot choose an arbitrary email.
create or replace function store_private.claim_customer_orders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
  v_claimed integer := 0;
begin
  if v_user_id is null or v_email = '' then
    raise exception 'An authenticated email account is required';
  end if;

  update public.store_orders
  set customer_id = v_user_id, updated_at = now()
  where lower(customer_email) = v_email
    and (customer_id is null or customer_id = v_user_id);

  get diagnostics v_claimed = row_count;
  return v_claimed;
end;
$$;

revoke all on function store_private.claim_customer_orders() from public, anon, authenticated;
grant execute on function store_private.claim_customer_orders() to authenticated;

create or replace function public.store_claim_customer_orders()
returns integer
language sql
security invoker
set search_path = ''
as $$
  select store_private.claim_customer_orders();
$$;

revoke all on function public.store_claim_customer_orders() from public, anon;
grant execute on function public.store_claim_customer_orders() to authenticated;
```

### 0009_store_entitlement_verification.sql

- Recovered source blob: `a0f933d50c02451f4f60cc88a2cdb44f4f190b39`

```sql
-- Secure, assignment-scoped entitlement search and collection/admission actions.
create or replace function store_private.search_store_entitlements(p_query text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_query text := btrim(coalesce(p_query, ''));
  v_results jsonb;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  if length(v_query) < 2 then return '[]'::jsonb; end if;

  select coalesce(jsonb_agg(to_jsonb(matches)), '[]'::jsonb) into v_results
  from (
    select
      e.id, e.entitlement_number, e.entitlement_type, e.quantity_covered,
      e.remaining_quantity, e.status, e.holder_name, e.issued_at,
      o.order_reference, o.customer_name, o.customer_email,
      p.name as product_name, p.category as product_category
    from public.store_entitlements e
    join public.store_order_items oi on oi.id=e.order_item_id
    join public.store_orders o on o.id=oi.order_id
    join public.store_products p on p.id=oi.product_id
    where store_private.can_moderate_product(oi.product_id)
      and (
        e.entitlement_number ilike '%'||v_query||'%'
        or coalesce(e.holder_name,'') ilike '%'||v_query||'%'
        or o.customer_name ilike '%'||v_query||'%'
        or o.customer_email ilike '%'||v_query||'%'
        or o.order_reference ilike '%'||v_query||'%'
        or p.name ilike '%'||v_query||'%'
      )
    order by e.issued_at desc
    limit 30
  ) matches;

  return v_results;
end;
$$;

create or replace function store_private.process_store_entitlement(
  p_entitlement_id uuid,
  p_action text,
  p_quantity integer default 1,
  p_notes text default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_entitlement public.store_entitlements%rowtype;
  v_product_id uuid;
  v_order_reference text;
  v_product_name text;
  v_new_remaining integer;
  v_new_status text;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  if p_action is null or p_action not in ('lookup','collect','redeem') then raise exception 'Unsupported verification action'; end if;

  select oi.product_id,o.order_reference,p.name
    into v_product_id,v_order_reference,v_product_name
  from public.store_entitlements e
  join public.store_order_items oi on oi.id=e.order_item_id
  join public.store_orders o on o.id=oi.order_id
  join public.store_products p on p.id=oi.product_id
  where e.id=p_entitlement_id;

  if v_product_id is null or not store_private.can_moderate_product(v_product_id) then
    raise exception 'You are not assigned to verify this item';
  end if;

  select * into v_entitlement
  from public.store_entitlements
  where id=p_entitlement_id
  for update;

  if p_action='lookup' then
    insert into public.store_verification_logs(entitlement_id,moderator_id,action,notes)
    values(p_entitlement_id,auth.uid(),'lookup',nullif(btrim(p_notes),''));
    return jsonb_build_object('ok',true,'action','lookup','entitlement_number',v_entitlement.entitlement_number,
      'entitlement_type',v_entitlement.entitlement_type,'status',v_entitlement.status,
      'remaining_quantity',v_entitlement.remaining_quantity,'quantity_covered',v_entitlement.quantity_covered);
  end if;

  if v_entitlement.status not in ('valid','partially_collected') or v_entitlement.remaining_quantity<=0 then
    raise exception 'This ticket or voucher is no longer valid for collection';
  end if;

  if p_action='collect' then
    if v_entitlement.entitlement_type<>'collection_voucher' then
      raise exception 'Only collection vouchers can be marked collected';
    end if;
    if p_quantity is null or p_quantity<1 or p_quantity>v_entitlement.remaining_quantity then
      raise exception 'Enter a collection quantity within the remaining voucher balance';
    end if;
    v_new_remaining:=v_entitlement.remaining_quantity-p_quantity;
    v_new_status:=case when v_new_remaining=0 then 'collected' else 'partially_collected' end;
    update public.store_entitlements
      set remaining_quantity=v_new_remaining,status=v_new_status,
          redeemed_at=case when v_new_remaining=0 then now() else redeemed_at end,
          redeemed_by=auth.uid()
      where id=p_entitlement_id;
    insert into public.store_verification_logs(entitlement_id,moderator_id,action,quantity,notes)
      values(p_entitlement_id,auth.uid(),'collected',p_quantity,nullif(btrim(p_notes),''));
  else
    if v_entitlement.entitlement_type<>'event_ticket' then
      raise exception 'Only event tickets can be admitted with this action';
    end if;
    update public.store_entitlements
      set remaining_quantity=0,status='redeemed',redeemed_at=now(),redeemed_by=auth.uid()
      where id=p_entitlement_id;
    v_new_remaining:=0;
    v_new_status:='redeemed';
    insert into public.store_verification_logs(entitlement_id,moderator_id,action,quantity,notes)
      values(p_entitlement_id,auth.uid(),'redeemed',1,nullif(btrim(p_notes),''));
  end if;

  return jsonb_build_object('ok',true,'action',p_action,'entitlement_number',v_entitlement.entitlement_number,
    'status',v_new_status,'remaining_quantity',v_new_remaining,'quantity_covered',v_entitlement.quantity_covered,
    'order_reference',v_order_reference,'product_name',v_product_name);
end;
$$;

revoke all on function store_private.search_store_entitlements(text) from public,anon,authenticated;
revoke all on function store_private.process_store_entitlement(uuid,text,integer,text) from public,anon,authenticated;
grant execute on function store_private.search_store_entitlements(text) to authenticated;
grant execute on function store_private.process_store_entitlement(uuid,text,integer,text) to authenticated;

create or replace function public.store_search_entitlements(p_query text)
returns jsonb language sql security invoker set search_path = ''
as $$ select store_private.search_store_entitlements(p_query); $$;

create or replace function public.store_process_entitlement(
  p_entitlement_id uuid,p_action text,p_quantity integer default 1,p_notes text default null
) returns jsonb language sql security invoker set search_path = ''
as $$ select store_private.process_store_entitlement(p_entitlement_id,p_action,p_quantity,p_notes); $$;

revoke all on function public.store_search_entitlements(text) from public,anon;
revoke all on function public.store_process_entitlement(uuid,text,integer,text) from public,anon;
grant execute on function public.store_search_entitlements(text) to authenticated;
grant execute on function public.store_process_entitlement(uuid,text,integer,text) to authenticated;
```

### 0010_store_lazy_checkout_expiry.sql

- Recovered source blob: `6c092abafc5ff50b1ea379f9a3a05b3616701a63`

```sql
-- Replace the five-minute inventory cleanup schedule with checkout-triggered cleanup.
-- Expired unpaid reservations are released inside the next checkout transaction.
create index if not exists store_orders_pending_reservation_expiry_idx
  on public.store_orders (reservation_expires_at)
  where payment_status = 'pending' and reservation_expires_at is not null;

do $$
declare
  v_job_id bigint;
begin
  if to_regclass('cron.job') is not null then
    select jobid into v_job_id
    from cron.job
    where jobname = 'store-expire-checkout-reservations'
    limit 1;
    if v_job_id is not null then
      perform cron.unschedule(v_job_id);
    end if;
  end if;
end;
$$;

create or replace function store_private.create_checkout_order(p_payload jsonb, p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_customer jsonb := coalesce(p_payload->'customer', '{}'::jsonb);
  v_items jsonb := p_payload->'items';
  v_item jsonb;
  v_product public.store_products%rowtype;
  v_order_id uuid;
  v_order_reference text;
  v_payment_reference text;
  v_payment_id uuid;
  v_name text;
  v_email text;
  v_phone text;
  v_subtotal numeric(12,2) := 0;
  v_due numeric(12,2) := 0;
  v_line_total numeric(12,2);
  v_line_due numeric(12,2);
  v_qty integer;
  v_fulfilment text;
  v_address jsonb;
  v_split integer[];
  v_attendees jsonb;
  v_has_deposit boolean := false;
  v_existing jsonb;
begin
  if p_idempotency_key is null or length(p_idempotency_key) < 16 or length(p_idempotency_key) > 128 then
    raise exception 'A valid checkout idempotency key is required';
  end if;

  -- Idempotent retries return their original order/payment without touching stock.
  select jsonb_build_object('order_id',o.id,'order_reference',o.order_reference,'payment_id',pay.id,
    'payment_reference',pay.payment_reference,'amount',pay.amount,'currency',pay.currency,
    'authorization_url',pay.provider_payload->>'authorization_url')
  into v_existing
  from public.store_orders o
  join public.store_payments pay on pay.order_id=o.id
  where o.idempotency_key=p_idempotency_key
  order by pay.created_at desc
  limit 1;
  if v_existing is not null then return v_existing; end if;

  -- Release expired unpaid reservations before validating available stock.
  -- This runs in the same transaction as the new checkout and has no scheduled polling.
  perform store_private.expire_checkout_reservations();

  if jsonb_typeof(v_items) <> 'array' or jsonb_array_length(v_items)<1 or jsonb_array_length(v_items)>20 then
    raise exception 'Your basket is empty or contains too many different items';
  end if;
  v_name:=nullif(btrim(v_customer->>'name'),'');
  v_email:=lower(nullif(btrim(v_customer->>'email'),''));
  v_phone:=nullif(btrim(v_customer->>'phone'),'');
  if v_name is null or v_email is null or v_email !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' then
    raise exception 'Enter a valid customer name and email address';
  end if;
  if exists(select 1 from jsonb_array_elements(v_items) x group by x->>'product_id' having count(*)>1) then
    raise exception 'A product can only appear once in the basket';
  end if;

  -- Reserve stock while holding product row locks in a stable order.
  for v_item in select value from jsonb_array_elements(v_items) order by value->>'product_id' loop
    if coalesce(v_item->>'product_id','') !~* '^[0-9a-f-]{36}$' then raise exception 'Invalid product in basket'; end if;
    v_qty:=(v_item->>'quantity')::integer;
    if v_qty<1 or v_qty>100 then raise exception 'Invalid item quantity'; end if;
    select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid for update;
    if not found or v_product.status<>'published' or not v_product.payment_required then
      raise exception 'One of the selected items is no longer available for purchase';
    end if;
    if v_product.max_per_order is not null and v_qty>v_product.max_per_order then
      raise exception 'The quantity exceeds the order limit for %',v_product.name;
    end if;
    if v_product.sales_mode='presale' and (
      (v_product.presale_opens_at is not null and now()<v_product.presale_opens_at) or
      (v_product.presale_closes_at is not null and now()>v_product.presale_closes_at)) then
      raise exception 'Presale is not currently open for %',v_product.name;
    end if;
    if not v_product.unlimited_stock and v_product.quantity_available is not null then
      if v_product.quantity_available<v_qty then raise exception 'There is not enough stock available for %',v_product.name; end if;
      update public.store_products set quantity_available=quantity_available-v_qty,updated_at=now() where id=v_product.id;
    end if;
    v_line_total:=v_product.price*v_qty;
    v_subtotal:=v_subtotal+v_line_total;
    if v_product.deposit_mode='fixed' and v_product.deposit_value is not null then
      v_line_due:=least(v_product.price,v_product.deposit_value)*v_qty; v_has_deposit:=true;
    elsif v_product.deposit_mode='percentage' and v_product.deposit_value is not null then
      v_line_due:=round(v_product.price*v_product.deposit_value/100,2)*v_qty; v_has_deposit:=true;
    else v_line_due:=v_line_total; end if;
    v_due:=v_due+v_line_due;
  end loop;
  if v_due<=0 then raise exception 'The payment amount must be greater than zero'; end if;

  v_address:=coalesce(p_payload->'delivery_address','null'::jsonb);
  v_order_reference:='CCG-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  v_order_id:=gen_random_uuid();
  v_payment_reference:='CCG-PAY-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20));
  insert into public.store_orders(id,order_reference,customer_name,customer_email,customer_phone,
    subtotal,delivery_fee,total_amount,amount_paid,balance_due,payment_status,fulfilment_status,
    delivery_address,notes,idempotency_key,reservation_expires_at)
  values(v_order_id,v_order_reference,v_name,v_email,v_phone,v_subtotal,0,v_subtotal,0,v_subtotal,
    'pending','pending',v_address,nullif(p_payload->>'notes',''),p_idempotency_key,now()+interval '30 minutes');

  for v_item in select value from jsonb_array_elements(v_items) order by value->>'product_id' loop
    select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid;
    v_qty:=(v_item->>'quantity')::integer;
    v_line_total:=v_product.price*v_qty;
    v_fulfilment:=coalesce(nullif(v_item->>'fulfilment_method',''),case
      when v_product.category='events' then 'event_admission'
      when v_product.category in ('apps','resources') then 'digital' else 'collection' end);
    if v_product.category='publications' and not(v_fulfilment=any(v_product.fulfilment_options)) then
      raise exception 'Invalid fulfilment method for %',v_product.name;
    end if;
    if v_product.category='events' and v_fulfilment<>'event_admission' then raise exception 'Invalid event fulfilment method'; end if;
    if v_product.category in ('apps','resources') and v_fulfilment<>'digital' then raise exception 'Invalid digital fulfilment method'; end if;
    select coalesce(array_agg(x::integer),'{}'::integer[]) into v_split
      from jsonb_array_elements_text(coalesce(v_item->'voucher_split','[]'::jsonb)) x;
    if v_fulfilment='collection' then
      if cardinality(v_split)=0 then v_split:=array[v_qty]; end if;
      if exists(select 1 from unnest(v_split) n where n<1) or
        (select coalesce(sum(n),0) from unnest(v_split) n)<>v_qty then
        raise exception 'Collection voucher quantities must add up to the purchased quantity';
      end if;
    else v_split:='{}'::integer[]; end if;
    v_attendees:=coalesce(v_item->'attendee_names','[]'::jsonb);
    if jsonb_typeof(v_attendees)<>'array' then raise exception 'Invalid attendee names'; end if;
    if v_product.category='events' and jsonb_array_length(v_attendees)>v_qty then
      raise exception 'There are more attendee names than tickets'; end if;
    insert into public.store_order_items(order_id,product_id,item_name_snapshot,unit_price,quantity,
      line_total,entitlement_split,fulfilment_method,delivery_address,attendee_names,item_notes)
    values(v_order_id,v_product.id,v_product.name,v_product.price,v_qty,v_line_total,v_split,v_fulfilment,
      case when v_fulfilment='delivery' then v_address else null end,v_attendees,nullif(v_item->>'notes',''));
  end loop;

  insert into public.store_payments(order_id,payment_reference,amount,currency,payment_kind,status)
  values(v_order_id,v_payment_reference,v_due,'NGN',
    case when v_has_deposit and v_due<v_subtotal then 'deposit' else 'full' end,'initiated')
  returning id into v_payment_id;
  return jsonb_build_object('order_id',v_order_id,'order_reference',v_order_reference,
    'payment_id',v_payment_id,'payment_reference',v_payment_reference,'amount',v_due,
    'currency','NGN','reservation_expires_at',now()+interval '30 minutes');
end;
$$;

revoke all on function store_private.create_checkout_order(jsonb,text) from public,anon,authenticated;
grant usage on schema store_private to service_role;
grant execute on function store_private.create_checkout_order(jsonb,text) to service_role;
```

### 0011_store_email_outbox.sql

- Recovered source blob: `8b0596e65fc246d1f5e48c28c19233de70964bb8`

```sql
-- Server-only transactional email outbox for Store receipts and event tickets.
-- Only service_role can read or mutate delivery state.
create table if not exists public.store_email_outbox (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.store_orders(id) on delete cascade,
  email_type text not null check (email_type in ('purchase_confirmation','event_tickets')),
  recipient_email text not null,
  status text not null default 'pending' check (status in ('pending','sending','sent','failed')),
  provider_message_id text,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sent_at timestamptz,
  unique(order_id,email_type)
);
create index if not exists store_email_outbox_pending_idx
  on public.store_email_outbox(status,created_at)
  where status in ('pending','failed');
alter table public.store_email_outbox enable row level security;
revoke all on public.store_email_outbox from public,anon,authenticated;
grant all on public.store_email_outbox to service_role;
```

### 0012_store_admin_order_fulfilment.sql

- Recovered source blob: `e076968f7af3f8a9ca980e3f2829bdbf74d79193`

```sql
-- Store administrators can update fulfilment status for fully paid orders.
-- Payment status remains immutable through this function; payment confirmation
-- is handled exclusively by the Paystack verification RPC.
create or replace function public.store_admin_update_order_fulfilment(
  p_order_id uuid,
  p_status text
) returns jsonb
language plpgsql
security definer
set search_path = public, store_private
as $$
declare
  updated_order public.store_orders;
begin
  if auth.uid() is null or not store_private.is_staff(array['super_admin','store_admin']) then
    raise exception 'Store administrator access required' using errcode = '42501';
  end if;
  if p_status not in ('pending','processing','partially_fulfilled','fulfilled','cancelled') then
    raise exception 'Invalid fulfilment status' using errcode = '22023';
  end if;
  update public.store_orders
     set fulfilment_status = p_status, updated_at = now()
   where id = p_order_id and payment_status = 'paid'
   returning * into updated_order;
  if not found then
    raise exception 'A fully paid order was not found' using errcode = 'P0002';
  end if;
  return jsonb_build_object(
    'id', updated_order.id,
    'order_reference', updated_order.order_reference,
    'fulfilment_status', updated_order.fulfilment_status
  );
end;
$$;

revoke all on function public.store_admin_update_order_fulfilment(uuid,text) from public, anon;
grant execute on function public.store_admin_update_order_fulfilment(uuid,text) to authenticated;
```

### 0013_store_admin_fulfilment_requires_paid_order.sql

- Recovered source blob: `04b1e0341abc4db21de852874ed7676ecaa75fcd`

```sql
-- Store administrators can update fulfilment status only after full payment.
-- Payment status itself remains controlled by the Paystack confirmation flow.
create or replace function public.store_admin_update_order_fulfilment(
  p_order_id uuid,
  p_status text
) returns jsonb
language plpgsql
security definer
set search_path = public, store_private
as $$
declare
  updated_order public.store_orders;
begin
  if auth.uid() is null or not store_private.is_staff(array['super_admin','store_admin']) then
    raise exception 'Store administrator access required' using errcode = '42501';
  end if;
  if p_status not in ('pending','processing','partially_fulfilled','fulfilled','cancelled') then
    raise exception 'Invalid fulfilment status' using errcode = '22023';
  end if;
  update public.store_orders
     set fulfilment_status = p_status, updated_at = now()
   where id = p_order_id and payment_status = 'paid'
   returning * into updated_order;
  if not found then
    raise exception 'A fully paid order was not found' using errcode = 'P0002';
  end if;
  return jsonb_build_object(
    'id', updated_order.id,
    'order_reference', updated_order.order_reference,
    'fulfilment_status', updated_order.fulfilment_status
  );
end;
$$;

revoke all on function public.store_admin_update_order_fulfilment(uuid,text) from public, anon;
grant execute on function public.store_admin_update_order_fulfilment(uuid,text) to authenticated;
```

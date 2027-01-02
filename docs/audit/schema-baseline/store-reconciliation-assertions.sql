-- Assertions for the disposable CCG World Store reconciliation job.
-- This file is run ONLY against the ephemeral local Supabase database in CI.

\echo 'Checking Store customer-order claim routines...'

DO $$
DECLARE
  v_signature regprocedure;
  v_definer boolean;
  v_config text[];
BEGIN
  FOREACH v_signature IN ARRAY ARRAY[
    'store_private.claim_customer_orders()'::regprocedure,
    'public.store_claim_customer_orders()'::regprocedure,
    'store_private.search_store_entitlements(text)'::regprocedure,
    'public.store_search_entitlements(text)'::regprocedure,
    'store_private.process_store_entitlement(uuid,text,integer,text)'::regprocedure,
    'public.store_process_entitlement(uuid,text,integer,text)'::regprocedure
  ] LOOP
    SELECT p.prosecdef, p.proconfig
      INTO v_definer, v_config
    FROM pg_proc p
    WHERE p.oid = v_signature;

    IF v_config IS NULL OR NOT ('search_path=""' = ANY(v_config)) THEN
      RAISE EXCEPTION 'Routine % does not pin an empty search_path: %', v_signature, v_config;
    END IF;

    IF v_signature::text LIKE 'store_private.%' AND NOT v_definer THEN
      RAISE EXCEPTION 'Private routine % must be SECURITY DEFINER', v_signature;
    END IF;
    IF v_signature::text LIKE 'public.%' AND v_definer THEN
      RAISE EXCEPTION 'Public wrapper % must be SECURITY INVOKER', v_signature;
    END IF;
  END LOOP;
END
$$;

\echo 'Checking exact execute-role boundaries...'

DO $$
BEGIN
  IF has_function_privilege('anon', 'store_private.claim_customer_orders()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.store_claim_customer_orders()', 'EXECUTE')
     OR has_function_privilege('anon', 'store_private.search_store_entitlements(text)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.store_search_entitlements(text)', 'EXECUTE')
     OR has_function_privilege('anon', 'store_private.process_store_entitlement(uuid,text,integer,text)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.store_process_entitlement(uuid,text,integer,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon must not execute customer-claim or entitlement routines';
  END IF;

  IF NOT has_function_privilege('authenticated', 'store_private.claim_customer_orders()', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.store_claim_customer_orders()', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'store_private.search_store_entitlements(text)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.store_search_entitlements(text)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'store_private.process_store_entitlement(uuid,text,integer,text)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.store_process_entitlement(uuid,text,integer,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated must retain intended execution on all six routines';
  END IF;

  IF has_schema_privilege('anon', 'store_private', 'USAGE')
     OR NOT has_schema_privilege('authenticated', 'store_private', 'USAGE') THEN
    RAISE EXCEPTION 'store_private schema usage grants do not match the reviewed boundary';
  END IF;
END
$$;

\echo 'Checking no production Store records were copied...'

DO $$
DECLARE
  v_table text;
  v_count bigint;
BEGIN
  FOREACH v_table IN ARRAY ARRAY[
    'store_orders','store_payments','store_order_items',
    'store_entitlements','store_verification_logs'
  ] LOOP
    EXECUTE format('SELECT count(*) FROM public.%I', v_table) INTO v_count;
    IF v_count <> 0 THEN
      RAISE EXCEPTION 'Unexpected customer/payment rows found in disposable schema fixture: %', v_table;
    END IF;
  END LOOP;
END
$$;

SELECT 'PASS: six routines, SECURITY modes, empty search_path, role grants, and empty customer tables verified.' AS result;

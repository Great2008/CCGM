-- Catalog extraction only; not a verified replayable migration.
-- Captured 2026-12-31. Review sequence ownership and extension dependencies.

CREATE TYPE public.census_member_status AS ENUM ('draft', 'pending', 'approved', 'rejected', 'requires_correction', 'archived');
CREATE TYPE public.census_role AS ENUM ('super_admin', 'general', 'district', 'station');

CREATE SEQUENCE IF NOT EXISTS public.census_audit_logs_id_seq AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 NO CYCLE; ALTER SEQUENCE public.census_audit_logs_id_seq OWNED BY census_audit_logs.id;
CREATE SEQUENCE IF NOT EXISTS public.census_change_history_id_seq AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 NO CYCLE; ALTER SEQUENCE public.census_change_history_id_seq OWNED BY census_change_history.id;
CREATE SEQUENCE IF NOT EXISTS public.census_member_seq AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 NO CYCLE;
CREATE SEQUENCE IF NOT EXISTS public.chronicle_article_revisions_id_seq AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 NO CYCLE;
CREATE SEQUENCE IF NOT EXISTS public.chronicle_audit_log_id_seq AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 NO CYCLE;

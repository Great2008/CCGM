-- CCG World live schema catalog extraction
-- Captured 2026-12-31 from production metadata only.
-- NOT a migration: do not apply as-is. See README.md for ordering and gaps.

CREATE OR REPLACE VIEW public.studio_community AS  SELECT id,
    video_id,
    title,
    description,
    category,
        CASE
            WHEN show_name THEN submitter_name
            ELSE NULL::text
        END AS shared_by,
    COALESCE(reviewed_at, created_at) AS published_at
   FROM studio_submissions
  WHERE status = 'approved'::text;;

CREATE TYPE public.census_member_status AS ENUM ('draft', 'pending', 'approved', 'rejected', 'requires_correction', 'archived');

CREATE TYPE public.census_role AS ENUM ('super_admin', 'general', 'district', 'station');

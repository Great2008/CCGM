-- Catalog extraction only; not a verified replayable migration.
-- Captured 2026-12-31. Review view security options and dependencies.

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

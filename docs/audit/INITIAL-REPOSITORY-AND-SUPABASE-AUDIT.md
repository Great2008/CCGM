# Initial CCG World Repository and Supabase Audit

**Audit date:** 2026-12-29  
**Repository:** `Great2008/CCGM`  
**Branch inspected:** `main`  
**Commit inspected:** `ca25bea6aafad8d3e25cf651935cde5cc68957ca`  
**Supabase project:** `CCG World` (`gxetxqlzuipiymdmibpt`)

This is an initial static/configuration audit, not a full penetration test or end-to-end acceptance test. Findings below must be verified and remediated in priority order.

## Repository baseline

- React 18, Vite 5, React Router 6, Supabase JS 2 and Capacitor 6.
- The same SPA currently serves both public church pages and member/app functions.
- Routes include Home, Bible, Hymnal, Devotional, Sermons, Sabbath School, Events, Live, Notifications, Timeline, Prayer Wall, Profile, Programme, Meal Ticket, Newsletter, Studio, Find Church, Gallery, About, Contact and other utilities.
- The current navigation is a long public-site navigation list rather than the agreed five-area app structure.
- The Bible is bundled as KJV JSON (~5.1 MB) and loaded locally; service worker caches it after first use.
- Hymnal includes audio playback for items with an audio URL. This is not proof of a complete downloadable Audio Bible.
- Content sync currently downloads six website JSON snapshots and writes them to localStorage independently. A failed multi-file sync can leave a mixed-generation cache.
- Service worker is v16 and handles route precache, API cache, Bible cache and push notifications.
- Current `package.json` has no test/lint/typecheck scripts. The repository tree did not show a package lockfile or a `supabase/migrations` history for the existing platform schema.
- README describes an older public website architecture and is materially out of date.
- Studio still calls the former `ccgworld.name.ng` host while canonical app URL/content sync use `ccgworld.org`.

## High-priority security and privacy findings

### S1 — Prayer request visibility is broader than the intended privacy model
Live RLS policy inspection shows `prayer_requests` has a SELECT policy with `USING (true)` and an INSERT policy for both anon and authenticated users with `WITH CHECK (true)`. Prayer replies are also publicly readable.

This is inconsistent with the agreed prayer visibility options (public/community, assembly-restricted, private). Do not launch new private prayer features on top of this policy. First determine whether the table contains sensitive records, then define and test explicit visibility and retention rules. Avoid destructive edits or bulk changes before data review.

### S2 — Supabase security advisor reports a SECURITY DEFINER view
The live advisor reports `public.studio_community` as a SECURITY DEFINER view (ERROR). Inspect its definition and consumer access. Prefer a security-invoker view on supported Postgres versions or a protected view/function in a non-exposed schema, with explicit grants and tests.

### S3 — Many SECURITY DEFINER functions are executable by anon/authenticated
The live advisor reports 23 SECURITY DEFINER functions executable by anon and 39 executable by authenticated users. These include census, role helper and Chronicle-related functions. Some may be intentionally callable and internally guarded; the advisor finding alone does not prove exploitability. Review each function body, argument validation, search_path, grants and RLS interaction. Do not mass-revoke or change function security blindly.

### S4 — Mutable search_path on database functions
The advisor reports nine functions with mutable search_path. Set a safe fixed search_path (or fully qualify object references) after reviewing function definitions and dependencies.

### S5 — Profile update permissions require trigger/function review
The profiles table allows users to update their own row. The table contains role, approval, suspension and church-title fields. Verify that database triggers/functions reliably prevent self-promotion, self-verification, suspension bypass and unauthorised changes. Client-side checks are not sufficient.

### S6 — Auth hardening is incomplete
Supabase advisors report leaked-password protection disabled and insufficient MFA options. Review current auth settings and enable appropriate controls, prioritising administrators and privileged roles. Any change to login/MFA requirements must include a recovery plan and user communication.

### S7 — Store email outbox has RLS enabled but no policies
Advisor reports `public.store_email_outbox` has RLS enabled without policies. This may be intentionally server-only. Verify grants and service access; do not create broad client policies just to clear the warning.

### S8 — Potentially unsafe service-role client module
`src/lib/supabaseAdmin.js` reads `VITE_SUPABASE_SERVICE_KEY`. Vite-prefixed variables are browser-build inputs. GitHub code search found no import/use of this module elsewhere in the current repository, so actual bundle exposure is not established. Treat this as a dangerous dormant module: remove it from client code or relocate privileged operations to a server-only API/Edge Function before reuse. Check build artifacts and deployment environment for any previously exposed key; rotate if exposure is confirmed.

## Architecture and data findings

- The live Supabase project has a large existing schema, including profiles, content, events, prayer, timeline/community, notifications, programme, census, Chronicle publishing, inbox and store modules.
- Every listed public table had RLS enabled at audit time, but RLS being enabled does not prove that its policies are correct.
- Live database migrations listed through this connection only show the recent store-related migration series. Existing app/platform schema changes are not represented in the repository's visible migration history. This is a source-of-truth and disaster-recovery gap.
- The database already contains census organisation/member/transfer concepts. Reuse or carefully reconcile them with the agreed organisation model; do not create a second competing membership system without understanding current census semantics and ownership.
- Chronicle appears to be a separate editorial/publishing subsystem with staff, departments, regions, authors, articles, revisions, editions and audit records. Assess it before designing another publishing engine.
- Inbox tables and a community Studio view already exist. Private messaging remains deferred in the product plan; preserve existing data and do not expose these capabilities more broadly by default.
- Store tables already exist in production. Store is not part of this initial app rebuild scope unless separately approved; do not add it to the new navigation or expand it during the foundation phase.

## Immediate remediation / next steps

1. Capture a complete schema, policy, function, trigger, view, storage and auth configuration baseline into version control.
2. Verify whether the live website and mobile app share this repository and deployment pipeline.
3. Review prayer-request and profile policies/triggers with safe test identities.
4. Inspect the SECURITY DEFINER view and functions, prioritising census, profile/role helpers and Chronicle.
5. Check whether any service-role key was ever present in Vercel build variables or distributed artifacts.
6. Add automated build, unit, RLS and critical-flow tests before schema redesign.
7. Establish a Supabase development branch or isolated test project before any database migration.
8. Implement the new app shell in the development branch while preserving existing route aliases and current production behaviour.

## Explicit non-actions

- No production database schema or data has been modified by this audit.
- No production secrets have been read or printed.
- No production deployment has been triggered.
- No existing feature or content has been deleted.


## Additional validation findings (2026-12-29)

### S9 — Membership approval can potentially be self-assigned through the profile update path
The live `profiles` table has a user-own UPDATE policy. The `guard_profile_update()` trigger protects the `role` and suspension fields, and `lock_email_verified()` protects `email_verified`; neither trigger protects the `approved` field. The client AuthContext's profile update method accepts arbitrary update fields. This means the current protections do not establish that an ordinary user cannot set their own `approved` flag. This is a critical membership-integrity issue to reproduce safely with a dedicated test account and then fix in a database migration by making approval server-controlled. Do not assume the client UI is a security boundary.

### S10 — Current app membership logic is incompatible with the agreed open community model
The live `is_member()` helper treats `profiles.approved = true` (or certain elevated roles) as membership. Timeline posts, comments and reactions require `is_member()`. This makes the existing community effectively approved-member-only, rather than available to all registered community participants. Do not simply weaken this helper globally: separate public-community participation from verified church membership and protect assembly spaces with distinct policies.

### S11 — Prayer data model has two different request tables
The live schema contains both `prayers` and `prayer_requests`. The current app's Prayer Wall uses `prayer_requests`, whose read policy is public and insert policy permits anonymous users. The separate `prayers` table is not the table used by that page. Before redesigning prayer, map existing consumers and records, then migrate toward one explicit visibility model without losing historical requests.

### S12 — The existing SECURITY DEFINER census operations include internal checks
Inspection of selected census function bodies shows that `census_archive_member` and `census_decide_transfer` check the caller's census role and MFA state and validate scope before writes. This illustrates why the advisor's broad SECURITY DEFINER warnings require per-function review rather than blanket revocation. The `role_of(uid)` helper, however, returns a profile role for an arbitrary supplied UUID and should be reviewed for unnecessary public exposure.

### Build pipeline note
The first development-branch validation run failed during Node setup because the workflow attempted npm caching without a committed lockfile. The workflow has been corrected to install dependencies without the cache option; the next run will validate the actual Vite build and client bundle.


## Related offline Bible / Ask Lamp source

A related repository was inspected: `Great2008/lampstand`.

- It contains an existing offline Ask Lamp implementation (`AskLamp.tsx`, `askLampEngine.ts`, `askLampStore.ts`) that searches local Bible text, hymns and an offline dictionary. Conversation history is stored locally in IndexedDB with a localStorage fallback; it is not a cloud chatbot.
- It contains an Audio Bible player (`Listen.tsx`, `player.ts`, `audioLib.ts`) with recorded chapter playback, device text-to-speech fallback, playback controls and book-level offline downloads.
- The separate `Great2008/lampstand-audio` repository has 66 published book releases (book-00 through book-65), each with a manifest asset. This is a concrete audio source to reuse, subject to licensing/attribution verification and availability tests.
- Lampstand currently uses Capacitor 7, while CCGM uses Capacitor 6. Its Bible data model is an array of books/chapters/strings; CCGM's bundled KJV structure is keyed by book IDs with verse objects. Direct component copying will not work without a data adapter.
- Integration approach: port the feature modules and adapt their interfaces/data contracts; do not merge the two apps wholesale or perform an unplanned Capacitor major upgrade. Preserve local-only Ask Lamp history by default. Add explicit user-controlled export/clear and never send private Ask Lamp conversations to church administrators.

This related source closes the earlier uncertainty about whether Ask Lamp and Audio Bible can be built from scratch: substantial working source already exists, so integration and compatibility work is the sensible route.


### S13 — Native push registration and server delivery do not currently match
The native registration path stores an FCM token in `push_subscriptions.endpoint` and uses sentinel values for `p256dh`/`auth`. The only push delivery function found in this repository is a Web Push sender using the `web-push` library and VAPID credentials. No FCM Admin SDK sender or native-token delivery path was found. This strongly suggests Android push delivery is not implemented end-to-end even though registration UI exists. Verify with a real test device and implement a separate authenticated FCM delivery path (or a supported unified provider) before treating native notifications as production-ready.


### S14 — Anonymous clients can read every profile column
Live privilege checks confirm `anon` has SELECT on the `profiles` table and SELECT on every listed column. The table has an anon SELECT policy named `public verify certificate` with `USING (true)`. Because this is a permissive RLS policy, anonymous visitors can read profile records beyond the limited fields needed for certificate verification, including email, phone, birthday, location, family names, role, suspension fields and other personal data. This is a critical privacy exposure and must be treated as the first database remediation. Replace broad profile-table certificate access with a narrow certificate-verification RPC or dedicated public view returning only the minimum certificate fields. Test as anon and authenticated users. Do not remove the certificate feature; secure its data contract.


## Requested app-branding and A Moment a Day follow-up (2026-12-29)

### S15 — Missing WebP logo references caused the in-app brand mark to disappear
The app shell and meal-ticket view referenced `/logo-sm.webp` and `/logo.webp`, and the service worker precached three WebP logo paths. None of those files exist in the tracked public directory. The committed `/logo.png` does exist and is also the source used for the PWA icon family. The native build workflow previously ran `cap add android` in CI without generating branded native resources, which left the Capacitor starter launcher icon in the APK. The follow-up branch now uses the committed logo for app UI and service-worker caching, bumps the cache version, removes missing favicon references, and generates Android launcher/splash resources from a 1024px derivative of the committed logo before building.

### S16 — A Moment a Day already has a live content source
The related `Great2008/CCGM-PWA` site contains the existing A Moment a Day experience at `/podcast`. The CCGM Supabase project also contains `public.podcast_episodes` with episode date, title, script, audio URL, duration, status and published fields, and the public-read policy is limited to published episodes. Existing published episodes and audio files are present in the `podcast-audio` storage bucket. The mobile app follow-up adds a matching listener experience using that same data source rather than duplicating content or creating another table. Episode metadata is added to the service-worker API cache; audio remains streamed from the existing public storage URLs and therefore requires connectivity unless separately downloaded.


---

## Live Supabase re-check — 2026-12-30

**Method:** Read-only project metadata, schema catalog, RLS policy catalog, migration history and Supabase security advisor inspection. No table contents, credentials or secret values were queried. No writes were performed.

### Environment and migration baseline

- The connected CCG World project is active and healthy, running PostgreSQL 17.
- No Supabase development branches currently exist.
- The remote migration history contains 12 entries, all named for the Store feature. The existing platform schema (profiles, prayer, community, census, Chronicle, etc.) is therefore not represented by a complete replayable migration history in this repository/project migration ledger.
- A Supabase branch created now would replay only the tracked migrations. It must not be treated as a faithful development copy of the full live schema until the baseline gap is resolved.

### Confirmed live policy findings

The live `pg_policies` catalog confirms:

- `profiles` has an anonymous SELECT policy named `public verify certificate` with an unconditional `true` predicate. This grants row visibility through that policy; actual column exposure also depends on table grants. The certificate-verification use case must be redesigned to return only the minimum public verification fields, rather than granting anonymous reads of the full profile row.
- `prayer_requests` has an unconditional public SELECT policy and permits INSERT from both anon and authenticated roles.
- `prayer_replies` has an unconditional public SELECT policy.
- `profiles: update own` permits a user to update their own row. The inspected `guard_profile_update()` trigger protects role and suspension fields, while `lock_email_verified()` protects email verification. Neither inspected trigger protects the `approved` field. Membership approval must be made server-controlled before membership features are expanded.

These are confirmed policy/trigger design weaknesses, not proof that a particular person's private record has been accessed. Assess existing records and intended workflows before remediation; do not delete or bulk-rewrite records.

### Current advisor snapshot

The Supabase security advisor currently reports:

| Finding | Count / severity |
| --- | ---: |
| SECURITY DEFINER view `public.studio_community` | 1 ERROR |
| SECURITY DEFINER functions executable by anon | 23 WARN |
| SECURITY DEFINER functions executable by authenticated | 39 WARN |
| Functions with mutable search_path | 9 WARN |
| Leaked-password protection disabled | 1 WARN |
| Insufficient MFA options | 1 WARN |
| RLS enabled without policy on `store_email_outbox` | 1 INFO |
| Extension `pg_net` in public schema | 1 WARN |

The function findings require per-function review of function bodies, grants, identity checks, argument validation, search_path and intended callers. They are not a reason to mass-revoke execution. The Store outbox may intentionally be server-only. Authentication hardening must be planned with administrator recovery and rollout in mind.

### Safe next sequence

1. Establish a complete, reviewable schema baseline (tables, types, constraints, indexes, grants, RLS policies, functions, triggers, views, storage configuration and relevant Auth settings) without copying production user data.
2. Resolve the migration-history mismatch before creating or trusting a development branch. Review any generated baseline carefully; do not blindly apply a generated snapshot to production.
3. Build an isolated development environment from the verified baseline and add test identities/data.
4. Reproduce the profile approval, anonymous profile-read and prayer visibility issues using test identities.
5. Design narrow fixes and automated regression tests for profile privacy, server-controlled approval, prayer visibility, SECURITY DEFINER functions/views and membership/community separation.
6. Apply and verify remediation only in the isolated environment. Production rollout requires a separately reviewed migration, backup/recovery plan and explicit approval.

**Current milestone status:** live read-only re-check complete; no development database branch created; no production database, Auth settings, data, secrets or deployment changed.




## Live schema inventory — 2026-12-31

**Scope and limitation:** This is a read-only catalog inventory of the connected production project, not a replayable schema dump. No row contents, storage object contents, credentials or secret values were read. The complete definitions must still be exported and reconciled into a tested migration baseline before a branch can be trusted.

### Project and object inventory

- Project: CCG World; PostgreSQL 17.6.1; region `eu-central-1`; status `ACTIVE_HEALTHY`.
- Public schema: 85 tables, 1 view, 54 functions.
- All 85 public tables have RLS enabled; none has FORCE ROW LEVEL SECURITY.
- Catalog counts: 85 primary-key constraints, 103 foreign-key constraints, 33 unique constraints, 79 check constraints, 185 indexes and 15 non-internal public-table triggers.
- Public enums: `census_member_status` (draft, pending, approved, rejected, requires_correction, archived) and `census_role` (super_admin, general, district, station).
- The public view is `studio_community`, selecting approved studio submissions and conditionally exposing submitter names.
- Four storage buckets exist: `apk`, `certificate-templates`, `media`, and `podcast-audio`. All four are configured public. Storage object policies include public read access for certificate templates, media and podcast audio; authenticated media upload; and super-admin certificate-template upload/delete.
- The remote migration ledger still contains only these 12 Store migrations: `20261225074410_ccg_world_store_foundation`, `20261225083752_store_use_existing_ccg_world_roles`, `20261225151424_store_secure_checkout_reservations`, `20261225151517_store_checkout_rpc_gateway`, `20261225151655_store_checkout_reservation_expiry`, `20261225153112_store_paystack_payment_confirmation`, `20261225153140_store_paystack_confirmation_gateway`, `20261225153214_store_paystack_confirmation_hardening`, `20261225173253_store_lazy_checkout_expiry`, `20261225185947_store_email_outbox`, `20261225210602_store_admin_order_fulfilment`, and `20261225210704_store_admin_fulfilment_requires_paid_order`.

### Public table inventory

```text
admin_audit_log
admin_letters
branch_suggestions
census_audit_logs
census_change_history
census_districts
census_members
census_settings
census_stations
census_transfers
census_users
census_verifications
certificate_templates
chronicle_albums
chronicle_article_revisions
chronicle_articles
chronicle_audit_log
chronicle_authors
chronicle_departments
chronicle_edition_articles
chronicle_editions
chronicle_pages
chronicle_photos
chronicle_regions
chronicle_staff
church_branches
email_delivery_logs
email_logs
event_registrations
events
gallery
hymn_favourites
hymns
inbox_messages
inbox_threads
live_chat
meal_checkins
member_follows
newsletter_subscribers
newsletters
notification_logs
podcast_episodes
podcast_generation_logs
post_reports
posts
prayer_prays
prayer_replies
prayer_requests
prayers
profiles
programme_agenda_items
programme_days
programme_rsvps
programme_sessions
programmes
push_subscriptions
sabbath_lessons
scheduled_notifications
sermon_notes
sermons
site_settings
store_categories
store_email_outbox
store_entitlements
store_fulfilments
store_inventory_logs
store_moderator_assignments
store_order_items
store_orders
store_payments
store_product_variants
store_products
store_receipts
store_staff
store_verification_logs
studio_items
studio_pins
studio_submissions
suspension_logs
suspension_recommendations
timeline_comments
timeline_posts
timeline_reactions
timeline_topics
topic_replies
```

### Critical profile privilege confirmation — S17

The earlier S14 finding is now conclusively confirmed at both table and column privilege levels: the `anon` role has table-level SELECT on `public.profiles`, and column-level SELECT privileges cover every profile column, including `email`, `phone`, `birthday`, `location`, `father_name`, `mother_name`, `role`, `approved`, `suspended` and suspension metadata. Combined with the unconditional anon SELECT RLS policy `public verify certificate`, this is a critical exposure of personal and administrative profile data to anonymous API callers. Anon also has broad table-level INSERT, UPDATE, DELETE, REFERENCES, TRIGGER and TRUNCATE privileges on this table; RLS may constrain row operations, but the privilege surface is unnecessarily broad and must be narrowed.

**Priority action:** immediately prepare a reviewed production incident/remediation plan. The safe target design is to revoke anon's direct table/column access and replace certificate lookup with a narrow, purpose-built RPC or view exposing only non-sensitive certificate verification fields. Before changing production, verify all client call sites, define the exact public response contract, test it in an isolated environment, and prepare rollback. This audit itself did not change production.

### Additional authorization observations

- 41 of the 54 public functions are SECURITY DEFINER. The inspected catalog indicates many have explicit `search_path=public`, while at least one has default function configuration. Function-level grant checks show several helper/trigger functions executable by anon and authenticated through inherited PUBLIC grants. Review each callable entry point and remove unnecessary execution grants only after confirming dependencies.
- The `studio_community` view definition is based on `studio_submissions` and is reported by the Supabase advisor as SECURITY DEFINER. Review conversion to `security_invoker=true` or a tightly controlled published-content projection.
- The current storage bucket configuration makes all four buckets public. This may be intentional for APK distribution, public media, templates or podcast playback, but it should be explicitly classified and verified against the intended content sensitivity. Public buckets do not provide private object access control.
- `prayer_requests` and `prayer_replies` remain publicly readable under unconditional policies. This requires a clear public/private prayer model and explicit consent/visibility semantics before the community experience expands.

### Baseline completion status

The catalog inventory is now recorded, but it is **not yet a complete migration baseline**: full table column definitions, defaults, all constraint/index DDL, grants, policy DDL, function bodies, trigger bodies, view options, storage metadata/policies, extension configuration and Auth settings still need a durable export and review. The generated TypeScript types are useful for application typing but are not a substitute for SQL DDL. No Supabase branch was created because the existing migration chain cannot reconstruct this schema. No production changes were made.




## Catalog baseline consolidation — 2026-12-31

A reviewable catalog extraction has now been consolidated under `docs/audit/schema-baseline/`. It captures the 85 public table column definitions, 300 table constraints, 67 standalone indexes (118 additional constraint-backed indexes are represented by the constraints), all 85 RLS enablement flags, 217 public policies across 84 tables, 15 non-internal public triggers, one public view, two enums, five sequences, table-level grants for anon/authenticated/service_role, metadata for all 54 public functions, four storage buckets, six storage policies and nine extensions.

This is a meaningful structural baseline, but not a replayable schema. Function bodies were deliberately not exported into Git because they require secret scanning and security review. Trigger declarations, policies and table DDL depend on functions, roles, extensions and Supabase-managed objects not yet captured. Auth settings, column grants/default privileges, publication/cron/network configuration, storage internals, sequence state, external integrations and data fixtures also remain outstanding. See `docs/audit/schema-baseline/README.md` for exact scope and files.

The 12 remote migration versions are recorded in the baseline README. Their corresponding SQL files were not found at the expected `supabase/migrations/<version>_<name>.sql` paths on the development branch. No Supabase branch was created and no production schema, data, grants, policies, Auth configuration or storage objects were modified.

**Decision:** do not attempt to replay these catalog fragments or create a development branch from the incomplete migration ledger. Next obtain a supported full schema dump, scan function bodies for secrets, reconcile the dump with the catalog extracts, and build/verify an isolated disposable database using synthetic test data only.

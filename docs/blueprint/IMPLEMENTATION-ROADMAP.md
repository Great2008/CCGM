# CCG World Rebuild — Implementation Roadmap

**Status:** Active working plan  
**Baseline branch:** `main`  
**Development branch:** `blueprint/ccg-world-foundation`  
**Baseline commit:** `ca25bea6aafad8d3e25cf651935cde5cc68957ca`

## Milestone checkpoint — 2026-12-30

- Phase 1 app foundation is implemented on the development branch; the draft pull request remains unmerged.
- Phase 0 repository and live Supabase read-only audit has been refreshed. See [the audit record](../audit/INITIAL-REPOSITORY-AND-SUPABASE-AUDIT.md).
- Confirmed policy weaknesses and security-advisor findings are documented. No production changes were made.
- The live database migration ledger contains only the Store migration series, so a faithful development database cannot yet be assumed from the current migration chain. No Supabase development branch exists.
- **Next gate:** capture and review a complete schema baseline, then establish an isolated database and test the critical authorization fixes there. Do not expand membership/community scope or merge the draft app PR until the security gate is passed.

## Product direction

CCG World is being remodelled as two distinct experiences backed by shared services:

- **Public website:** discovery, church identity and history, public information, public publications, events, contact and search visibility.
- **Mobile app:** daily spiritual growth, Bible and study, worship resources, fellowship, member services, offline access and personalised communications.
- **Shared platform:** Supabase data/auth/storage, content publishing, media, organisational records, permissions, notifications and sync APIs.

The app is member-focused but not member-exclusive. Public resources remain accessible without a verified church membership. Account registration, community participation, recognised church membership and administrative authority are separate concepts.

## Agreed product decisions

- Hybrid spiritual companion + Bible/study library + church fellowship identity.
- Integrated, structured Christian community; not an unrestricted social network or WhatsApp clone.
- Website and app are separate experiences with shared backend/content services.
- Full overhaul delivered incrementally; preserve working features and existing records.
- Organisation model is extensible and must reflect the church's actual approved structure.
- Open registration with a separate membership claim and verification workflow.
- Assembly membership, followed assemblies and formal transfers are distinct.
- Public community participation requires an account; protected fellowship spaces require appropriate verified membership.
- Community identity is hybrid: private account identity, restricted church identity and member-controlled public identity.
- Administration is hybrid: full web console and limited mobile administration.
- Administrator appointments are delegated only within documented authority.
- Official publishing is distributed under central standards and scoped publishing authority.
- Communications are hybrid and audience-scoped; publishing does not automatically send a push notification.
- Private messaging is deferred until consent, safeguarding, moderation and youth protections are ready.
- Core navigation: Home, Word, Worship, Fellowship and Profile; notifications are globally accessible.

## Implementation sequence

### Phase 0 — Baseline and safety (current)
1. Audit the complete repository, build pipeline, current routes and feature behaviour.
2. Inspect the live Supabase schema, RLS policies, functions, views, storage and auth configuration.
3. Establish a recoverable development branch and preserve production data.
4. Capture the live schema as version-controlled migrations before any schema changes.
5. Resolve confirmed critical security/privacy issues before expanding community or membership features.
6. Verify baseline web and Android builds.

### Phase 1 — Experience foundation
1. Establish separate website and app route/layout boundaries.
2. Introduce the app navigation shell and responsive design tokens.
3. Reuse current Bible, hymnal, devotional, sermon and Sabbath School features through stable feature modules.
4. Add app-specific home dashboard and global notification access.
5. Keep existing URLs and route aliases working during migration.

### Phase 2 — Identity and organisation
1. Separate user profile, church membership, organisation hierarchy and scoped roles.
2. Implement membership claims, verification, transfer requests, review history and appeals.
3. Model organisation nodes with parent-child relationships; do not hard-code unverified hierarchy labels.
4. Implement delegated administrator appointments and scoped permissions.

### Phase 3 — Spiritual and worship experience
1. Bible, audio Bible, reading plans, notes, highlights and bookmarks.
2. Devotionals and Sabbath School.
3. Hymnal, sermons, audio/video, live services and saved listening.
4. Offline downloads, reliable sync, storage controls and recovery.

### Phase 4 — Church communications and events
1. Structured official content and approval/publishing workflow.
2. Central, regional, assembly and followed-ministry audiences.
3. Structured event records, registration and event communications.
4. Separate publishing from push notification delivery.

### Phase 5 — Fellowship and community
1. Public community spaces for registered participants.
2. Verified assembly/regional spaces.
3. Prayer requests with explicit visibility controls.
4. Testimonies with moderation and separate consent for website republication.
5. Reporting, blocking, muting, moderator queues, appeals and audit trails.
6. Safeguarding and age-appropriate controls before public launch.

### Phase 6 — Administration, quality and release
1. Web administration console and limited mobile admin actions.
2. Accessibility, performance, low-bandwidth and offline QA.
3. Security tests, RLS tests, role/permission tests and end-to-end workflows.
4. Android release candidate, staged rollout and production deployment after acceptance.

## Engineering rules

- Do not replace the current application wholesale.
- Do not change production database schema until migrations are captured and a safe development database is available.
- Do not expose service-role/secret keys in browser or mobile builds.
- Enforce authorization in database policies and trusted server-side code, not by hiding UI controls.
- Do not use user-editable profile metadata as an authorization source.
- Keep private notes, Ask Lamp conversations and private prayer content inaccessible to ordinary administrators unless the user explicitly shares them through a defined workflow.
- Keep app and website experiences separate while reusing content and backend services.
- Keep offline-first behaviour intentional and test it on real Android devices.
- No feature is considered complete until build, functional, security and regression checks pass.

## Acceptance gates

A phase is ready to merge only when:
- The web production build passes.
- The Android build passes.
- Existing routes and critical features have regression coverage.
- Relevant database/RLS and permission tests pass.
- Offline and low-connectivity behaviour is checked where applicable.
- No production data is lost or silently rewritten.
- The user can review the result before production deployment.

## Open validation items

- Confirm the church's official organisational levels and terminology.
- Confirm the actual constitutional/administrative authority for appointments, membership verification and appeals.
- Confirm safeguarding and age/consent policy for minors.
- Confirm the intended public/private visibility rules for member profiles, prayer requests and testimonies.
- Confirm current production website deployment ownership and whether its source is this repository or a separate repository.




## Milestone 2 checkpoint — live schema inventory (2026-12-31)

- Read-only catalog inventory is recorded in the audit document. It identifies 85 public tables (all RLS-enabled), 1 public view, 54 public functions, 15 public-table triggers, 185 indexes, 85 primary keys, 103 foreign keys, 33 unique constraints and 79 check constraints.
- The live project has four public storage buckets and two public enums. The audit records the table inventory and the 12-entry remote migration ledger.
- **Critical issue confirmed:** anonymous clients have table-level SELECT and SELECT on every column of `public.profiles`, paired with an unconditional anonymous SELECT policy. This exposes sensitive personal and administrative profile fields. Anon also has unnecessarily broad table privileges on this table. Treat this as the top security remediation.
- The public `studio_community` view is flagged by the Supabase advisor as SECURITY DEFINER. Prayer request/reply visibility also needs an explicit privacy decision.
- The live catalog inventory is not yet a replayable SQL baseline. No development branch was created because the remote migration history omits the wider schema. Do not create a branch or apply migrations until the full DDL baseline and migration strategy are verified.
- Next engineering gate: export and review complete DDL in a controlled environment, build a faithful isolated database, add test users, then implement and regression-test narrow profile verification, server-controlled membership approval, prayer visibility, and view/function privilege fixes. Production changes remain gated on explicit approval and a rollback plan.

**Production impact:** none. This checkpoint used catalog-only reads; no data, policies, grants, Auth settings, storage objects, secrets or deployments were changed.




## Schema baseline consolidation checkpoint — 2026-12-31

- Consolidated a catalog-only baseline under `docs/audit/schema-baseline/`: table/column DDL, constraints, standalone indexes, RLS and policy definitions, triggers, view/type/sequence definitions, table grants, function metadata, storage inventory and extensions.
- Captured all 85 public table column layouts, 300 constraints, 185 total indexes (67 standalone; 118 constraint-backed), 217 policies across 84 tables, 15 triggers, one view and 54 public functions. No application rows or secrets were exported.
- This is not a replayable migration. Function bodies, Auth and managed Supabase configuration, full grants/ownership, data-independent external dependencies and other platform metadata remain incomplete. The 12 remote Store migration records have no matching files at the expected migration paths on the dev branch.
- No database branch was created; no production writes were performed. Next gate is a supported full schema dump, secret scan and reconciliation, followed by a disposable isolated database seeded only with synthetic fixtures. Security remediations remain test-only until that gate passes.


## Experience foundation follow-up — 2027-01-02

- Added consistent native-app page gutters while preserving the full-bleed Bible reading surface.
- Updated the app's daily-verse floating banner to sit above the fixed bottom navigation, including Android safe-area spacing; the public website presentation remains unchanged.
- Standardised app navigation, home shortcuts and daily-verse action icons on Lucide React.
- Dark-mode contrast remains an explicitly deferred visual QA item and is not marked complete.
- Web and signed Android build checks are required for this UI milestone; on-device light/dark appearance and navigation interaction still require acceptance testing.
- The next backend/security gate remains unchanged: obtain a complete replayable schema baseline, reconcile migration history, and create an isolated synthetic-data database before authorization or production schema changes.

-- CCG World live schema catalog extraction
-- Captured 2026-12-31 from production metadata only.
-- NOT a migration: do not apply as-is. See README.md for ordering and gaps.

ALTER TABLE public.admin_audit_log ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Super admin read audit log" ON public.admin_audit_log AS PERMISSIVE FOR SELECT TO public USING (is_super_admin());
ALTER TABLE public.admin_audit_log ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "admin_audit_log: editor insert" ON public.admin_audit_log AS PERMISSIVE FOR INSERT TO public WITH CHECK (is_editor_or_above());
ALTER TABLE public.admin_audit_log ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "admin_audit_log: mod/admin insert" ON public.admin_audit_log AS PERMISSIVE FOR INSERT TO public WITH CHECK (is_mod_or_admin());
ALTER TABLE public.admin_letters ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "admin_letters: admin all" ON public.admin_letters AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.branch_suggestions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "branch_suggestions: admin all" ON public.branch_suggestions AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.branch_suggestions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "users insert own" ON public.branch_suggestions AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.census_audit_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY audit_read ON public.census_audit_logs AS PERMISSIVE FOR SELECT TO public USING (((census_role() = 'super_admin'::census_role) AND census_mfa_ok()));
ALTER TABLE public.census_change_history ENABLE ROW LEVEL SECURITY;\nCREATE POLICY history_read ON public.census_change_history AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM census_members m
  WHERE (m.id = census_change_history.member_id))));
ALTER TABLE public.census_districts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY districts_read ON public.census_districts AS PERMISSIVE FOR SELECT TO public USING (((census_role() IS NOT NULL) AND census_mfa_ok()));
ALTER TABLE public.census_districts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY districts_write ON public.census_districts AS PERMISSIVE FOR ALL TO public USING (((census_role() = 'super_admin'::census_role) AND census_mfa_ok())) WITH CHECK (((census_role() = 'super_admin'::census_role) AND census_mfa_ok()));
ALTER TABLE public.census_members ENABLE ROW LEVEL SECURITY;\nCREATE POLICY members_insert ON public.census_members AS PERMISSIVE FOR INSERT TO public WITH CHECK ((census_mfa_ok() AND (census_role() = 'station'::census_role) AND (station_id = census_station()) AND (status = ANY (ARRAY['draft'::census_member_status, 'pending'::census_member_status]))));
ALTER TABLE public.census_members ENABLE ROW LEVEL SECURITY;\nCREATE POLICY members_read ON public.census_members AS PERMISSIVE FOR SELECT TO public USING ((census_mfa_ok() AND (((census_role() = 'station'::census_role) AND (station_id = census_station())) OR ((census_role() = 'district'::census_role) AND (district_id = census_district()) AND (status <> 'draft'::census_member_status)) OR ((census_role() = 'general'::census_role) AND (status = 'approved'::census_member_status)))));
ALTER TABLE public.census_members ENABLE ROW LEVEL SECURITY;\nCREATE POLICY members_update ON public.census_members AS PERMISSIVE FOR UPDATE TO public USING ((census_mfa_ok() AND (census_role() = 'station'::census_role) AND (station_id = census_station()) AND (status = ANY (ARRAY['draft'::census_member_status, 'requires_correction'::census_member_status, 'approved'::census_member_status])))) WITH CHECK (((station_id = census_station()) AND (status = ANY (ARRAY['draft'::census_member_status, 'pending'::census_member_status]))));
ALTER TABLE public.census_settings ENABLE ROW LEVEL SECURITY;\nCREATE POLICY settings_all ON public.census_settings AS PERMISSIVE FOR ALL TO public USING (((census_role() = 'super_admin'::census_role) AND census_mfa_ok())) WITH CHECK (((census_role() = 'super_admin'::census_role) AND census_mfa_ok()));
ALTER TABLE public.census_stations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY stations_read ON public.census_stations AS PERMISSIVE FOR SELECT TO public USING (((census_role() IS NOT NULL) AND census_mfa_ok()));
ALTER TABLE public.census_stations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY stations_write ON public.census_stations AS PERMISSIVE FOR ALL TO public USING (((census_role() = 'super_admin'::census_role) AND census_mfa_ok())) WITH CHECK (((census_role() = 'super_admin'::census_role) AND census_mfa_ok()));
ALTER TABLE public.census_transfers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY transfers_read ON public.census_transfers AS PERMISSIVE FOR SELECT TO public USING ((census_mfa_ok() AND ((census_role() = 'general'::census_role) OR ((census_role() = 'station'::census_role) AND ((census_station() = from_station_id) OR (census_station() = to_station_id))) OR ((census_role() = 'district'::census_role) AND ((census_district() = from_district_id) OR (census_district() = to_district_id))))));
ALTER TABLE public.census_users ENABLE ROW LEVEL SECURITY;\nCREATE POLICY users_read ON public.census_users AS PERMISSIVE FOR SELECT TO public USING (((user_id = auth.uid()) OR (census_mfa_ok() AND ((census_role() = ANY (ARRAY['super_admin'::census_role, 'general'::census_role])) OR ((census_role() = 'district'::census_role) AND ((district_id = census_district()) OR (station_id IN ( SELECT census_stations.id
   FROM census_stations
  WHERE (census_stations.district_id = census_district())))))))));
ALTER TABLE public.census_users ENABLE ROW LEVEL SECURITY;\nCREATE POLICY users_write ON public.census_users AS PERMISSIVE FOR ALL TO public USING (((census_role() = 'super_admin'::census_role) AND census_mfa_ok())) WITH CHECK (((census_role() = 'super_admin'::census_role) AND census_mfa_ok()));
ALTER TABLE public.census_verifications ENABLE ROW LEVEL SECURITY;\nCREATE POLICY verifications_read ON public.census_verifications AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM census_members m
  WHERE (m.id = census_verifications.member_id))));
ALTER TABLE public.certificate_templates ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public can read active templates" ON public.certificate_templates AS PERMISSIVE FOR SELECT TO public USING ((active = true));
ALTER TABLE public.chronicle_albums ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle albums manage" ON public.chronicle_albums AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_albums ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle albums read" ON public.chronicle_albums AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((((status = 'published'::text) AND (published_at <= now())) OR chronicle_is_editor()));
ALTER TABLE public.chronicle_article_revisions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle revisions read" ON public.chronicle_article_revisions AS PERMISSIVE FOR SELECT TO authenticated USING (chronicle_is_editor());
ALTER TABLE public.chronicle_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle articles delete" ON public.chronicle_articles AS PERMISSIVE FOR DELETE TO authenticated USING ((chronicle_role() = 'chief_editor'::text));
ALTER TABLE public.chronicle_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle articles insert" ON public.chronicle_articles AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((chronicle_role() IS NOT NULL));
ALTER TABLE public.chronicle_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle articles public read" ON public.chronicle_articles AS PERMISSIVE FOR SELECT TO anon, authenticated USING (((status = 'published'::text) AND (published_at <= now())));
ALTER TABLE public.chronicle_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle articles staff read" ON public.chronicle_articles AS PERMISSIVE FOR SELECT TO authenticated USING ((chronicle_is_editor() OR ((chronicle_role() IS NOT NULL) AND (created_by = auth.uid()))));
ALTER TABLE public.chronicle_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle articles update" ON public.chronicle_articles AS PERMISSIVE FOR UPDATE TO authenticated USING ((chronicle_is_editor() OR ((chronicle_role() IS NOT NULL) AND (created_by = auth.uid()) AND (status = ANY (ARRAY['draft'::text, 'changes_requested'::text]))))) WITH CHECK ((chronicle_is_editor() OR (created_by = auth.uid())));
ALTER TABLE public.chronicle_audit_log ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle audit read" ON public.chronicle_audit_log AS PERMISSIVE FOR SELECT TO authenticated USING ((chronicle_role() = 'chief_editor'::text));
ALTER TABLE public.chronicle_authors ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle authors manage" ON public.chronicle_authors AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_authors ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle authors read" ON public.chronicle_authors AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.chronicle_departments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle departments manage" ON public.chronicle_departments AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_departments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle departments read" ON public.chronicle_departments AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((is_active OR chronicle_is_editor()));
ALTER TABLE public.chronicle_edition_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle edition articles manage" ON public.chronicle_edition_articles AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_edition_articles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle edition articles read" ON public.chronicle_edition_articles AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((chronicle_is_editor() OR (EXISTS ( SELECT 1
   FROM chronicle_editions e
  WHERE ((e.id = chronicle_edition_articles.edition_id) AND (e.status = 'published'::text) AND (e.published_at <= now()))))));
ALTER TABLE public.chronicle_editions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle editions manage" ON public.chronicle_editions AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_editions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle editions read" ON public.chronicle_editions AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((((status = 'published'::text) AND (published_at <= now())) OR chronicle_is_editor()));
ALTER TABLE public.chronicle_pages ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle pages manage" ON public.chronicle_pages AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_pages ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle pages read" ON public.chronicle_pages AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.chronicle_photos ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle photos manage" ON public.chronicle_photos AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_photos ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle photos read" ON public.chronicle_photos AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((chronicle_is_editor() OR (EXISTS ( SELECT 1
   FROM chronicle_albums a
  WHERE ((a.id = chronicle_photos.album_id) AND (a.status = 'published'::text) AND (a.published_at <= now()))))));
ALTER TABLE public.chronicle_regions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle regions manage" ON public.chronicle_regions AS PERMISSIVE FOR ALL TO authenticated USING (chronicle_is_editor()) WITH CHECK (chronicle_is_editor());
ALTER TABLE public.chronicle_regions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle regions read" ON public.chronicle_regions AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.chronicle_staff ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle staff manage" ON public.chronicle_staff AS PERMISSIVE FOR ALL TO authenticated USING ((chronicle_role() = 'chief_editor'::text)) WITH CHECK ((chronicle_role() = 'chief_editor'::text));
ALTER TABLE public.chronicle_staff ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "chronicle staff read" ON public.chronicle_staff AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR chronicle_is_editor()));
ALTER TABLE public.church_branches ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "church_branches: admin all" ON public.church_branches AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.church_branches ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "public read branches" ON public.church_branches AS PERMISSIVE FOR SELECT TO public USING ((active = true));
ALTER TABLE public.email_delivery_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff view email logs" ON public.email_delivery_logs AS PERMISSIVE FOR SELECT TO public USING (is_mod_or_admin());
ALTER TABLE public.email_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "email_logs: admin all" ON public.email_logs AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff register walk-ins" ON public.event_registrations AS PERMISSIVE FOR INSERT TO public WITH CHECK (is_mod_or_admin());
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users manage own registrations" ON public.event_registrations AS PERMISSIVE FOR ALL TO public USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "regs: admin all" ON public.event_registrations AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "regs: member insert" ON public.event_registrations AS PERMISSIVE FOR INSERT TO public WITH CHECK ((is_member() AND (auth.uid() = user_id)));
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "regs: own delete" ON public.event_registrations AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "regs: own read" ON public.event_registrations AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = user_id));
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "events: admin" ON public.events AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "events: read" ON public.events AS PERMISSIVE FOR SELECT TO public USING (((published = true) OR is_admin()));
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "admins update gallery" ON public.gallery AS PERMISSIVE FOR UPDATE TO public USING (is_admin()) WITH CHECK (is_admin());
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "gallery: admin" ON public.gallery AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "gallery: editor all" ON public.gallery AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "gallery: read" ON public.gallery AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.hymn_favourites ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "users manage own favourites" ON public.hymn_favourites AS PERMISSIVE FOR ALL TO public USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.hymns ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public read hymns" ON public.hymns AS PERMISSIVE FOR SELECT TO public USING ((published = true));
ALTER TABLE public.inbox_messages ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "inbox_messages: admin" ON public.inbox_messages AS PERMISSIVE FOR ALL TO public USING (is_admin()) WITH CHECK (is_admin());
ALTER TABLE public.inbox_threads ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "inbox_threads: admin" ON public.inbox_threads AS PERMISSIVE FOR ALL TO public USING (is_admin()) WITH CHECK (is_admin());
ALTER TABLE public.live_chat ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read live chat" ON public.live_chat AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.live_chat ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Authenticated users can chat" ON public.live_chat AS PERMISSIVE FOR INSERT TO public WITH CHECK (((auth.uid() = user_id) AND (auth.uid() IS NOT NULL)));
ALTER TABLE public.live_chat ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "admin delete" ON public.live_chat AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());
ALTER TABLE public.live_chat ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "authenticated read" ON public.live_chat AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.live_chat ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "users insert own" ON public.live_chat AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.meal_checkins ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manage meal checkins" ON public.meal_checkins AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.meal_checkins ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users view own meal checkins" ON public.meal_checkins AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = user_id));
ALTER TABLE public.member_follows ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members can follow others" ON public.member_follows AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = follower_id));
ALTER TABLE public.member_follows ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members can see all follows" ON public.member_follows AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.member_follows ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members can unfollow" ON public.member_follows AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = follower_id));
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY anon_insert ON public.newsletter_subscribers AS PERMISSIVE FOR INSERT TO anon WITH CHECK (true);
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY auth_insert ON public.newsletter_subscribers AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "newsletter_subscribers: admin all" ON public.newsletter_subscribers AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "newsletter_subscribers: editor read" ON public.newsletter_subscribers AS PERMISSIVE FOR SELECT TO public USING (is_editor_or_above());
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY service_all ON public.newsletter_subscribers AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);
ALTER TABLE public.newsletters ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public can read newsletters" ON public.newsletters AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.newsletters ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manage newsletters" ON public.newsletters AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.newsletters ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "newsletters: editor all" ON public.newsletters AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.notification_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public can read notification logs" ON public.notification_logs AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.notification_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "notif_logs: admin all" ON public.notification_logs AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.notification_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "notification_logs: mod insert" ON public.notification_logs AS PERMISSIVE FOR INSERT TO public WITH CHECK (is_mod_or_admin());
ALTER TABLE public.podcast_episodes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Admins manage episodes" ON public.podcast_episodes AS PERMISSIVE FOR ALL TO public USING (is_admin()) WITH CHECK (is_admin());
ALTER TABLE public.podcast_episodes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public read published episodes" ON public.podcast_episodes AS PERMISSIVE FOR SELECT TO public USING ((published = true));
ALTER TABLE public.podcast_episodes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "podcast_episodes: editor all" ON public.podcast_episodes AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.podcast_generation_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "staff read podcast logs" ON public.podcast_generation_logs AS PERMISSIVE FOR SELECT TO public USING (is_mod_or_admin());
ALTER TABLE public.post_reports ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Admins can read all reports" ON public.post_reports AS PERMISSIVE FOR SELECT TO public USING (is_admin());
ALTER TABLE public.post_reports ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users can report posts" ON public.post_reports AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = reporter_id));
ALTER TABLE public.post_reports ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users can see own reports" ON public.post_reports AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = reporter_id));
ALTER TABLE public.post_reports ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members can report posts" ON public.post_reports AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = reporter_id));
ALTER TABLE public.post_reports ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members see own reports" ON public.post_reports AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = reporter_id));
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "posts: admin" ON public.posts AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "posts: editor all" ON public.posts AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "posts: read" ON public.posts AS PERMISSIVE FOR SELECT TO public USING (((published = true) OR is_admin()));
ALTER TABLE public.prayer_prays ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read prayer prays" ON public.prayer_prays AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.prayer_prays ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Members can delete own prayer prays" ON public.prayer_prays AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.prayer_prays ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Members can insert prayer prays" ON public.prayer_prays AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.prayer_prays ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "prayer_prays: mod/admin delete any" ON public.prayer_prays AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());
ALTER TABLE public.prayer_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read prayer replies" ON public.prayer_replies AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.prayer_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Members can delete own prayer replies" ON public.prayer_replies AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.prayer_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Members can insert prayer replies" ON public.prayer_replies AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.prayer_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "prayer_replies: mod/admin delete any" ON public.prayer_replies AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());
ALTER TABLE public.prayer_requests ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can insert prayer requests" ON public.prayer_requests AS PERMISSIVE FOR INSERT TO anon, authenticated WITH CHECK (true);
ALTER TABLE public.prayer_requests ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read prayer requests" ON public.prayer_requests AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.prayer_requests ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "prayer_requests: mod/admin delete" ON public.prayer_requests AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());
ALTER TABLE public.prayers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Allow public insert on prayers" ON public.prayers AS PERMISSIVE FOR INSERT TO anon, authenticated WITH CHECK (true);
ALTER TABLE public.prayers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "prayers: anyone submit" ON public.prayers AS PERMISSIVE FOR INSERT TO anon, authenticated WITH CHECK (true);
ALTER TABLE public.prayers ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "prayers: mod/admin all" ON public.prayers AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: admin delete" ON public.profiles AS PERMISSIVE FOR DELETE TO public USING (is_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: admin read" ON public.profiles AS PERMISSIVE FOR SELECT TO public USING (is_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: admin update" ON public.profiles AS PERMISSIVE FOR UPDATE TO public USING (is_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: insert on signup" ON public.profiles AS PERMISSIVE FOR INSERT TO public WITH CHECK (true);
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: mod read" ON public.profiles AS PERMISSIVE FOR SELECT TO public USING (is_mod_or_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: mod update" ON public.profiles AS PERMISSIVE FOR UPDATE TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: read own" ON public.profiles AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = id));
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "profiles: update own" ON public.profiles AS PERMISSIVE FOR UPDATE TO public USING ((auth.uid() = id));
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "public verify certificate" ON public.profiles AS PERMISSIVE FOR SELECT TO anon USING (true);
ALTER TABLE public.programme_agenda_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_agenda_items: admin all" ON public.programme_agenda_items AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.programme_agenda_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_agenda_items: mod all" ON public.programme_agenda_items AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.programme_agenda_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_agenda_items: public read" ON public.programme_agenda_items AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.programme_days ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_days: admin all" ON public.programme_days AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.programme_days ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_days: mod all" ON public.programme_days AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.programme_days ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_days: public read" ON public.programme_days AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.programme_rsvps ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_rsvps: admin all" ON public.programme_rsvps AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.programme_rsvps ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_rsvps: mod all" ON public.programme_rsvps AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.programme_rsvps ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_rsvps: own delete" ON public.programme_rsvps AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.programme_rsvps ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_rsvps: own insert" ON public.programme_rsvps AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.programme_rsvps ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_rsvps: own read" ON public.programme_rsvps AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = user_id));
ALTER TABLE public.programme_sessions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_sessions: admin all" ON public.programme_sessions AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.programme_sessions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_sessions: mod all" ON public.programme_sessions AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.programme_sessions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programme_sessions: public read" ON public.programme_sessions AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.programmes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programmes: admin all" ON public.programmes AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.programmes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programmes: mod all" ON public.programmes AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.programmes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "programmes: public read" ON public.programmes AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "push: admin all" ON public.push_subscriptions AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "push: delete own" ON public.push_subscriptions AS PERMISSIVE FOR DELETE TO public USING (((auth.uid() = user_id) OR (user_id IS NULL)));
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "push: insert anon or auth" ON public.push_subscriptions AS PERMISSIVE FOR INSERT TO public WITH CHECK (true);
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "push: select all" ON public.push_subscriptions AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "users manage own push subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR ALL TO public USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.sabbath_lessons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sabbath: admin all" ON public.sabbath_lessons AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.sabbath_lessons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sabbath: public read" ON public.sabbath_lessons AS PERMISSIVE FOR SELECT TO public USING ((published = true));
ALTER TABLE public.sabbath_lessons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sabbath_lessons: editor all" ON public.sabbath_lessons AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.scheduled_notifications ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "scheduled_notifications: admin all" ON public.scheduled_notifications AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.sermon_notes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users delete own notes" ON public.sermon_notes AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.sermon_notes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users insert own notes" ON public.sermon_notes AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.sermon_notes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users read own notes" ON public.sermon_notes AS PERMISSIVE FOR SELECT TO public USING (((auth.uid() = user_id) OR (is_public = true)));
ALTER TABLE public.sermon_notes ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users update own notes" ON public.sermon_notes AS PERMISSIVE FOR UPDATE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.sermons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sermons: admin" ON public.sermons AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.sermons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sermons: editor all" ON public.sermons AS PERMISSIVE FOR ALL TO public USING (is_editor_or_above()) WITH CHECK (is_editor_or_above());
ALTER TABLE public.sermons ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "sermons: read" ON public.sermons AS PERMISSIVE FOR SELECT TO public USING (((published = true) OR is_admin()));
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "settings: admin write" ON public.site_settings AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "settings: public read" ON public.site_settings AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "site_settings: mod live" ON public.site_settings AS PERMISSIVE FOR ALL TO public USING ((is_mod_or_admin() AND (key = 'live'::text))) WITH CHECK ((is_mod_or_admin() AND (key = 'live'::text)));
ALTER TABLE public.store_categories ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public reads active categories" ON public.store_categories AS PERMISSIVE FOR SELECT TO anon, authenticated USING (is_active);
ALTER TABLE public.store_categories ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manages categories" ON public.store_categories AS PERMISSIVE FOR ALL TO authenticated USING (store_private.is_staff()) WITH CHECK (store_private.is_staff());
ALTER TABLE public.store_entitlements ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Customers read own entitlements" ON public.store_entitlements AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (store_order_items oi
     JOIN store_orders o ON ((o.id = oi.order_id)))
  WHERE ((oi.id = store_entitlements.order_item_id) AND (o.customer_id = auth.uid())))));
ALTER TABLE public.store_entitlements ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff and assigned moderators read entitlements" ON public.store_entitlements AS PERMISSIVE FOR SELECT TO authenticated USING ((store_private.is_staff() OR (EXISTS ( SELECT 1
   FROM store_order_items oi
  WHERE ((oi.id = store_entitlements.order_item_id) AND store_private.can_moderate_product(oi.product_id))))));
ALTER TABLE public.store_fulfilments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff and assigned moderators read fulfilments" ON public.store_fulfilments AS PERMISSIVE FOR SELECT TO authenticated USING ((store_private.is_staff() OR (EXISTS ( SELECT 1
   FROM store_order_items oi
  WHERE ((oi.id = store_fulfilments.order_item_id) AND store_private.can_moderate_product(oi.product_id))))));
ALTER TABLE public.store_inventory_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff reads inventory logs" ON public.store_inventory_logs AS PERMISSIVE FOR SELECT TO authenticated USING (store_private.is_staff());
ALTER TABLE public.store_moderator_assignments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manages assignments" ON public.store_moderator_assignments AS PERMISSIVE FOR ALL TO authenticated USING (store_private.is_staff()) WITH CHECK (store_private.is_staff());
ALTER TABLE public.store_order_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff reads order items" ON public.store_order_items AS PERMISSIVE FOR SELECT TO authenticated USING ((store_private.is_staff() OR (EXISTS ( SELECT 1
   FROM store_orders o
  WHERE ((o.id = store_order_items.order_id) AND (o.customer_id = auth.uid())))) OR store_private.can_moderate_product(product_id)));
ALTER TABLE public.store_orders ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Customers read own orders" ON public.store_orders AS PERMISSIVE FOR SELECT TO authenticated USING ((customer_id = auth.uid()));
ALTER TABLE public.store_orders ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff and assigned moderators read orders" ON public.store_orders AS PERMISSIVE FOR SELECT TO authenticated USING (store_private.can_access_order(id));
ALTER TABLE public.store_payments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Customers read own payments" ON public.store_payments AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM store_orders o
  WHERE ((o.id = store_payments.order_id) AND (o.customer_id = auth.uid())))));
ALTER TABLE public.store_payments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff reads payments" ON public.store_payments AS PERMISSIVE FOR SELECT TO authenticated USING (store_private.is_staff());
ALTER TABLE public.store_product_variants ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public reads active variants" ON public.store_product_variants AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((is_active AND (EXISTS ( SELECT 1
   FROM store_products p
  WHERE ((p.id = store_product_variants.product_id) AND (p.status = 'published'::text))))));
ALTER TABLE public.store_product_variants ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manages variants" ON public.store_product_variants AS PERMISSIVE FOR ALL TO authenticated USING (store_private.is_staff()) WITH CHECK (store_private.is_staff());
ALTER TABLE public.store_products ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public reads published products" ON public.store_products AS PERMISSIVE FOR SELECT TO anon, authenticated USING ((status = 'published'::text));
ALTER TABLE public.store_products ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff manages products" ON public.store_products AS PERMISSIVE FOR ALL TO authenticated USING (store_private.is_staff()) WITH CHECK (store_private.is_staff());
ALTER TABLE public.store_receipts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Customers read own receipts" ON public.store_receipts AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM store_orders o
  WHERE ((o.id = store_receipts.order_id) AND (o.customer_id = auth.uid())))));
ALTER TABLE public.store_receipts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff reads receipts" ON public.store_receipts AS PERMISSIVE FOR SELECT TO authenticated USING (store_private.is_staff());
ALTER TABLE public.store_staff ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff reads staff roster" ON public.store_staff AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR store_private.is_staff()));
ALTER TABLE public.store_staff ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Super admins manage staff" ON public.store_staff AS PERMISSIVE FOR ALL TO authenticated USING (store_private.is_staff(ARRAY['super_admin'::text])) WITH CHECK (store_private.is_staff(ARRAY['super_admin'::text]));
ALTER TABLE public.store_verification_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Staff and assigned moderators read verification logs" ON public.store_verification_logs AS PERMISSIVE FOR SELECT TO authenticated USING ((store_private.is_staff() OR (moderator_id = auth.uid())));
ALTER TABLE public.studio_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Authenticated users can submit content" ON public.studio_items AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((status = 'pending'::text) AND (published = false) AND (submitted_by = auth.uid())));
ALTER TABLE public.studio_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Public can view published studio items" ON public.studio_items AS PERMISSIVE FOR SELECT TO public USING (((status = 'published'::text) AND (published = true)));
ALTER TABLE public.studio_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users can view their own submissions" ON public.studio_items AS PERMISSIVE FOR SELECT TO authenticated USING ((submitted_by = auth.uid()));
ALTER TABLE public.studio_items ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "studio_items: admin all" ON public.studio_items AS PERMISSIVE FOR ALL TO public USING (is_admin()) WITH CHECK (is_admin());
ALTER TABLE public.studio_pins ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "public read" ON public.studio_pins AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.studio_pins ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "studio_pins: admin all" ON public.studio_pins AS PERMISSIVE FOR ALL TO public USING (is_admin());
ALTER TABLE public.studio_pins ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "studio_pins: mod all" ON public.studio_pins AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.studio_submissions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "members read own submissions" ON public.studio_submissions AS PERMISSIVE FOR SELECT TO public USING ((auth.uid() = user_id));
ALTER TABLE public.studio_submissions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "staff read all submissions" ON public.studio_submissions AS PERMISSIVE FOR SELECT TO public USING (is_mod_or_admin());
ALTER TABLE public.suspension_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Admins can read all logs" ON public.suspension_logs AS PERMISSIVE FOR SELECT TO public USING (is_admin());
ALTER TABLE public.suspension_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Users can insert own logs" ON public.suspension_logs AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.suspension_logs ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "suspension_logs: mod" ON public.suspension_logs AS PERMISSIVE FOR ALL TO public USING (is_mod_or_admin()) WITH CHECK (is_mod_or_admin());
ALTER TABLE public.suspension_recommendations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "recs: read" ON public.suspension_recommendations AS PERMISSIVE FOR SELECT TO public USING ((is_super_admin() OR (recommended_by = auth.uid()) OR (is_admin() AND (role_of(target_id) = ANY (ARRAY['member'::text, 'editor'::text])))));
ALTER TABLE public.suspension_recommendations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "recs: recommend admins" ON public.suspension_recommendations AS PERMISSIVE FOR INSERT TO public WITH CHECK (((source = 'manual'::text) AND (status = 'pending'::text) AND (recommended_by = auth.uid()) AND (target_id <> auth.uid()) AND is_mod_or_admin() AND (role_of(target_id) = 'admin'::text)));
ALTER TABLE public.suspension_recommendations ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "recs: review" ON public.suspension_recommendations AS PERMISSIVE FOR UPDATE TO public USING ((is_super_admin() OR (is_admin() AND (role_of(target_id) = ANY (ARRAY['member'::text, 'editor'::text]))))) WITH CHECK ((is_super_admin() OR (is_admin() AND (role_of(target_id) = ANY (ARRAY['member'::text, 'editor'::text])))));
ALTER TABLE public.timeline_comments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tcomment: insert" ON public.timeline_comments AS PERMISSIVE FOR INSERT TO public WITH CHECK ((is_member() AND (auth.uid() = user_id)));
ALTER TABLE public.timeline_comments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tcomment: own or mod/admin delete" ON public.timeline_comments AS PERMISSIVE FOR DELETE TO public USING (((auth.uid() = user_id) OR is_mod_or_admin()));
ALTER TABLE public.timeline_comments ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tcomment: read" ON public.timeline_comments AS PERMISSIVE FOR SELECT TO public USING (is_member());
ALTER TABLE public.timeline_posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tposts: insert" ON public.timeline_posts AS PERMISSIVE FOR INSERT TO public WITH CHECK ((is_member() AND (auth.uid() = user_id)));
ALTER TABLE public.timeline_posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tposts: mod/admin update" ON public.timeline_posts AS PERMISSIVE FOR UPDATE TO public USING (is_mod_or_admin());
ALTER TABLE public.timeline_posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tposts: own or mod/admin delete" ON public.timeline_posts AS PERMISSIVE FOR DELETE TO public USING (((auth.uid() = user_id) OR is_mod_or_admin()));
ALTER TABLE public.timeline_posts ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "tposts: read" ON public.timeline_posts AS PERMISSIVE FOR SELECT TO public USING (is_member());
ALTER TABLE public.timeline_reactions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "treact: delete" ON public.timeline_reactions AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.timeline_reactions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "treact: insert" ON public.timeline_reactions AS PERMISSIVE FOR INSERT TO public WITH CHECK ((is_member() AND (auth.uid() = user_id)));
ALTER TABLE public.timeline_reactions ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "treact: read" ON public.timeline_reactions AS PERMISSIVE FOR SELECT TO public USING (is_member());
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read topics" ON public.timeline_topics AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can view topics" ON public.timeline_topics AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Authenticated users can create topics" ON public.timeline_topics AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Author can delete own topic" ON public.timeline_topics AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY public_read_topics ON public.timeline_topics AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "timeline_topics: mod/admin delete" ON public.timeline_topics AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());
ALTER TABLE public.timeline_topics ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "timeline_topics: mod/admin update" ON public.timeline_topics AS PERMISSIVE FOR UPDATE TO public USING (is_mod_or_admin());
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can read topic replies" ON public.topic_replies AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Anyone can view replies" ON public.topic_replies AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Authenticated users can create replies" ON public.topic_replies AS PERMISSIVE FOR INSERT TO public WITH CHECK ((auth.uid() = user_id));
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "Author can delete own reply" ON public.topic_replies AS PERMISSIVE FOR DELETE TO public USING ((auth.uid() = user_id));
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY public_read_topic_replies ON public.topic_replies AS PERMISSIVE FOR SELECT TO public USING (true);
ALTER TABLE public.topic_replies ENABLE ROW LEVEL SECURITY;\nCREATE POLICY "topic_replies: mod/admin delete" ON public.topic_replies AS PERMISSIVE FOR DELETE TO public USING (is_mod_or_admin());

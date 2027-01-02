-- CCG World live schema catalog extraction
-- Captured 2026-12-31 from production metadata only.
-- NOT a migration: do not apply as-is. See README.md for ordering and gaps.

CREATE TRIGGER census_members_after_trg AFTER INSERT OR UPDATE ON census_members FOR EACH ROW EXECUTE FUNCTION census_members_after();
CREATE TRIGGER census_members_before_trg BEFORE INSERT OR UPDATE ON census_members FOR EACH ROW EXECUTE FUNCTION census_members_before();
CREATE TRIGGER chronicle_albums_touch_trg BEFORE INSERT OR UPDATE ON chronicle_albums FOR EACH ROW EXECUTE FUNCTION chronicle_touch();
CREATE TRIGGER chronicle_article_guard_trg BEFORE INSERT OR UPDATE ON chronicle_articles FOR EACH ROW EXECUTE FUNCTION chronicle_article_guard();
CREATE TRIGGER chronicle_article_revision_trg AFTER UPDATE ON chronicle_articles FOR EACH ROW EXECUTE FUNCTION chronicle_article_revision();
CREATE TRIGGER chronicle_articles_audit_trg AFTER INSERT OR DELETE OR UPDATE ON chronicle_articles FOR EACH ROW EXECUTE FUNCTION chronicle_audit();
CREATE TRIGGER chronicle_editions_audit_trg AFTER INSERT OR DELETE OR UPDATE ON chronicle_editions FOR EACH ROW EXECUTE FUNCTION chronicle_audit();
CREATE TRIGGER chronicle_editions_touch_trg BEFORE INSERT OR UPDATE ON chronicle_editions FOR EACH ROW EXECUTE FUNCTION chronicle_touch();
CREATE TRIGGER recommend_on_reports AFTER INSERT ON post_reports FOR EACH ROW EXECUTE FUNCTION recommend_on_reports();
CREATE TRIGGER guard_profile_update BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION guard_profile_update();
CREATE TRIGGER lock_email_verified BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION lock_email_verified();
CREATE TRIGGER sermon_notes_updated_at BEFORE UPDATE ON sermon_notes FOR EACH ROW EXECUTE FUNCTION update_sermon_notes_timestamp();
CREATE TRIGGER studio_items_updated_at BEFORE UPDATE ON studio_items FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER on_comment_change AFTER INSERT OR DELETE ON timeline_comments FOR EACH ROW EXECUTE FUNCTION update_comment_count();
CREATE TRIGGER trg_touch_topic_on_reply AFTER INSERT ON topic_replies FOR EACH ROW EXECUTE FUNCTION touch_timeline_topic();

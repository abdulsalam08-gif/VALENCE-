-- PHASE 3H — RLS POLICY REMEDIATION (STAGING-VALIDATED)
-- Project: valence-phase2-test (staging bbalabtjwztafugjhmau)
-- Executed & validated: 2026-11-18. NOT yet applied to live (gdgeogzmrvxtwdqtlwbu).
-- Covers 84 tables (82 original gap tables + class_schedules + classrooms, also gaps).
-- All policies least-privilege; no blanket USING(true) on sensitive tables.

-- ============ CATEGORY A — PUBLIC-READ (catalog/reference) ============
-- SELECT to authenticated (public data); writes admin/service only.
CREATE POLICY courses_select_public ON public.courses AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY courses_write_admin ON public.courses AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY courses_update_admin ON public.courses AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY courses_delete_admin ON public.courses AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY course_topics_select_public ON public.course_topics AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY course_topics_write_admin ON public.course_topics AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY course_topics_update_admin ON public.course_topics AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY course_topics_delete_admin ON public.course_topics AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY textbooks_select_public ON public.textbooks AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY textbooks_write_admin ON public.textbooks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY textbooks_update_admin ON public.textbooks AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY textbooks_delete_admin ON public.textbooks AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY delivery_zones_select_public ON public.delivery_zones AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY delivery_zones_write_admin ON public.delivery_zones AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY delivery_zones_update_admin ON public.delivery_zones AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY delivery_zones_delete_admin ON public.delivery_zones AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY examination_levels_select_public ON public.examination_levels AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY examination_levels_write_admin ON public.examination_levels AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY examination_levels_update_admin ON public.examination_levels AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY examination_levels_delete_admin ON public.examination_levels AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY programmes_select_public ON public.programmes AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY programmes_write_admin ON public.programmes AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY programmes_update_admin ON public.programmes AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY programmes_delete_admin ON public.programmes AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY exemption_guidelines_select_public ON public.exemption_guidelines AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY exemption_guidelines_write_admin ON public.exemption_guidelines AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_guidelines_update_admin ON public.exemption_guidelines AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_guidelines_delete_admin ON public.exemption_guidelines AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY exemption_qualifications_select_public ON public.exemption_qualifications AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY exemption_qualifications_write_admin ON public.exemption_qualifications AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_qualifications_update_admin ON public.exemption_qualifications AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_qualifications_delete_admin ON public.exemption_qualifications AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY exemption_course_mappings_select_public ON public.exemption_course_mappings AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY exemption_course_mappings_write_admin ON public.exemption_course_mappings AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_course_mappings_update_admin ON public.exemption_course_mappings AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY exemption_course_mappings_delete_admin ON public.exemption_course_mappings AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

-- faqs: published only
CREATE POLICY faqs_select_published ON public.faqs AS PERMISSIVE FOR SELECT TO authenticated USING ((is_published = true) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY faqs_write_admin ON public.faqs AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY faqs_update_admin ON public.faqs AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY faqs_delete_admin ON public.faqs AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY fee_components_select_public ON public.fee_components AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY fee_components_write_admin ON public.fee_components AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY fee_components_update_admin ON public.fee_components AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY fee_components_delete_admin ON public.fee_components AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY programme_fee_settings_select_public ON public.programme_fee_settings AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY programme_fee_settings_write_admin ON public.programme_fee_settings AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY programme_fee_settings_update_admin ON public.programme_fee_settings AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY programme_fee_settings_delete_admin ON public.programme_fee_settings AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY discount_rules_select_public ON public.discount_rules AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY discount_rules_write_admin ON public.discount_rules AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY discount_rules_update_admin ON public.discount_rules AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY discount_rules_delete_admin ON public.discount_rules AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY promotional_banners_select_active ON public.promotional_banners AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active = true) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY promotional_banners_write_admin ON public.promotional_banners AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY promotional_banners_update_admin ON public.promotional_banners AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY promotional_banners_delete_admin ON public.promotional_banners AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY forum_categories_select_public ON public.forum_categories AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY forum_categories_write_admin ON public.forum_categories AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY forum_categories_update_admin ON public.forum_categories AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY forum_categories_delete_admin ON public.forum_categories AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY discussion_categories_select_public ON public.discussion_categories AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY discussion_categories_write_admin ON public.discussion_categories AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY discussion_categories_update_admin ON public.discussion_categories AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY discussion_categories_delete_admin ON public.discussion_categories AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY examination_sessions_select_public ON public.examination_sessions AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY examination_sessions_write_admin ON public.examination_sessions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY examination_sessions_update_admin ON public.examination_sessions AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY examination_sessions_delete_admin ON public.examination_sessions AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

-- competitions: non-draft public
CREATE POLICY competitions_select_public ON public.competitions AS PERMISSIVE FOR SELECT TO authenticated USING ((status <> 'draft'::text) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competitions_write_admin ON public.competitions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competitions_update_admin ON public.competitions AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competitions_delete_admin ON public.competitions AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY competition_rounds_select_public ON public.competition_rounds AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY competition_rounds_write_admin ON public.competition_rounds AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competition_rounds_update_admin ON public.competition_rounds AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competition_rounds_delete_admin ON public.competition_rounds AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY competition_subjects_select_public ON public.competition_subjects AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY competition_subjects_write_admin ON public.competition_subjects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competition_subjects_update_admin ON public.competition_subjects AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY competition_subjects_delete_admin ON public.competition_subjects AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY cpd_webinars_select_published ON public.cpd_webinars AS PERMISSIVE FOR SELECT TO authenticated USING ((status = 'published'::text) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY cpd_webinars_write_admin ON public.cpd_webinars AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY cpd_webinars_update_admin ON public.cpd_webinars AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY cpd_webinars_delete_admin ON public.cpd_webinars AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

-- discussion content
CREATE POLICY discussion_posts_select_published ON public.discussion_posts AS PERMISSIVE FOR SELECT TO authenticated USING ((status = 'published'::text) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_posts_insert_own ON public.discussion_posts AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_posts_update_own_admin ON public.discussion_posts AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_posts_delete_own_admin ON public.discussion_posts AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY discussion_comments_select_public ON public.discussion_comments AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY discussion_comments_insert_own ON public.discussion_comments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_comments_update_own_admin ON public.discussion_comments AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_comments_delete_own_admin ON public.discussion_comments AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY forum_threads_select_public ON public.forum_threads AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY forum_threads_insert_own ON public.forum_threads AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY forum_threads_update_own_admin ON public.forum_threads AS PERMISSIVE FOR UPDATE TO authenticated USING ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY forum_threads_delete_own_admin ON public.forum_threads AS PERMISSIVE FOR DELETE TO authenticated USING ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY forum_replies_select_public ON public.forum_replies AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY forum_replies_insert_own ON public.forum_replies AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY forum_replies_update_own_admin ON public.forum_replies AS PERMISSIVE FOR UPDATE TO authenticated USING ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY forum_replies_delete_own_admin ON public.forum_replies AS PERMISSIVE FOR DELETE TO authenticated USING ((author_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY discussion_likes_select_own ON public.discussion_likes AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_likes_insert_own ON public.discussion_likes AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_likes_delete_own ON public.discussion_likes AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY discussion_bookmarks_select_own ON public.discussion_bookmarks AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_bookmarks_insert_own ON public.discussion_bookmarks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY discussion_bookmarks_delete_own ON public.discussion_bookmarks AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY hall_of_fame_entries_select_public ON public.hall_of_fame_entries AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY hall_of_fame_entries_write_service ON public.hall_of_fame_entries AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY hall_of_fame_entries_update_admin ON public.hall_of_fame_entries AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY hall_of_fame_entries_delete_admin ON public.hall_of_fame_entries AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY school_top_valence_students_select_public ON public.school_top_valence_students AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY school_top_valence_students_write_service ON public.school_top_valence_students AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY school_top_valence_students_update_admin ON public.school_top_valence_students AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user()) WITH CHECK ((auth.role() = 'service_role'::text) OR is_admin_user());
CREATE POLICY school_top_valence_students_delete_admin ON public.school_top_valence_students AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text) OR is_admin_user());

CREATE POLICY competition_teams_select_public ON public.competition_teams AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY competition_teams_insert_admin ON public.competition_teams AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_teams_update_own_admin ON public.competition_teams AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_teams_delete_admin ON public.competition_teams AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

-- ============ CATEGORY B — OWNERSHIP-SCOPED (personal data) ============
-- Ownership resolved via profiles.user_id = auth.uid().
CREATE POLICY profile_photos_select_own_admin ON public.profile_photos AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY profile_photos_insert_own_admin ON public.profile_photos AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY profile_photos_update_own_admin ON public.profile_photos AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY profile_photos_delete_own_admin ON public.profile_photos AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

-- student_notes / flashcard_decks / reading_progress / study_plans / study_sessions / study_sessions_log / syllabus_progress: own CRUD + admin
CREATE POLICY student_notes_select_own_admin ON public.student_notes AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_notes_insert_own_admin ON public.student_notes AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_notes_update_own_admin ON public.student_notes AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_notes_delete_own_admin ON public.student_notes AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY flashcard_decks_select_own_admin ON public.flashcard_decks AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY flashcard_decks_insert_own_admin ON public.flashcard_decks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY flashcard_decks_update_own_admin ON public.flashcard_decks AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY flashcard_decks_delete_own_admin ON public.flashcard_decks AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY reading_progress_select_own_admin ON public.reading_progress AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY reading_progress_insert_own_admin ON public.reading_progress AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY reading_progress_update_own_admin ON public.reading_progress AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY reading_progress_delete_own_admin ON public.reading_progress AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY study_plans_select_own_admin ON public.study_plans AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_plans_insert_own_admin ON public.study_plans AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_plans_update_own_admin ON public.study_plans AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_plans_delete_own_admin ON public.study_plans AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY study_sessions_select_own_admin ON public.study_sessions AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_insert_own_admin ON public.study_sessions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_update_own_admin ON public.study_sessions AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_delete_own_admin ON public.study_sessions AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY study_sessions_log_select_own_admin ON public.study_sessions_log AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_log_insert_own_admin ON public.study_sessions_log AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_log_update_own_admin ON public.study_sessions_log AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_sessions_log_delete_own_admin ON public.study_sessions_log AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY syllabus_progress_select_own_admin ON public.syllabus_progress AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY syllabus_progress_insert_own_admin ON public.syllabus_progress AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY syllabus_progress_update_own_admin ON public.syllabus_progress AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY syllabus_progress_delete_own_admin ON public.syllabus_progress AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

-- enrolments / tuition_enrolments / class_attendance: select own; writes admin/service
CREATE POLICY enrolments_select_own_admin ON public.enrolments AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY enrolments_write_admin ON public.enrolments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY enrolments_update_admin ON public.enrolments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY enrolments_delete_admin ON public.enrolments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY tuition_enrolments_select_own_admin ON public.tuition_enrolments AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tuition_enrolments_write_admin ON public.tuition_enrolments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tuition_enrolments_update_admin ON public.tuition_enrolments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tuition_enrolments_delete_admin ON public.tuition_enrolments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY event_registrations_select_own_admin ON public.event_registrations AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY event_registrations_insert_own_admin ON public.event_registrations AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY event_registrations_update_own_admin ON public.event_registrations AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY event_registrations_delete_own_admin ON public.event_registrations AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY cpd_webinar_registrations_select_own_admin ON public.cpd_webinar_registrations AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY cpd_webinar_registrations_write_admin ON public.cpd_webinar_registrations AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY cpd_webinar_registrations_update_admin ON public.cpd_webinar_registrations AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY cpd_webinar_registrations_delete_admin ON public.cpd_webinar_registrations AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY student_profiles_select_own_admin ON public.student_profiles AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_profiles_insert_own_admin ON public.student_profiles AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_profiles_update_own_admin ON public.student_profiles AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY student_profiles_delete_own_admin ON public.student_profiles AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY user_privacy_settings_select_own_admin ON public.user_privacy_settings AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY user_privacy_settings_insert_own_admin ON public.user_privacy_settings AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (user_id = auth.uid()));
CREATE POLICY user_privacy_settings_update_own_admin ON public.user_privacy_settings AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (user_id = auth.uid())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (user_id = auth.uid()));
CREATE POLICY user_privacy_settings_delete_own_admin ON public.user_privacy_settings AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (user_id = auth.uid()));

CREATE POLICY connection_requests_select_own_admin ON public.connection_requests AS PERMISSIVE FOR SELECT TO authenticated USING (((sender_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR (receiver_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY connection_requests_insert_own_admin ON public.connection_requests AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((sender_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY connection_requests_update_admin ON public.connection_requests AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY connection_requests_delete_admin ON public.connection_requests AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY assignment_submissions_select_own_admin ON public.assignment_submissions AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY assignment_submissions_insert_own_admin ON public.assignment_submissions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY assignment_submissions_update_own_admin ON public.assignment_submissions AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY assignment_submissions_delete_own_admin ON public.assignment_submissions AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY class_attendance_select_own_admin ON public.class_attendance AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY class_attendance_write_admin ON public.class_attendance AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY class_attendance_update_admin ON public.class_attendance AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY class_attendance_delete_admin ON public.class_attendance AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_team_members_select_own_admin ON public.competition_team_members AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_team_members_insert_own_admin ON public.competition_team_members AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_team_members_update_own_admin ON public.competition_team_members AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_team_members_delete_own_admin ON public.competition_team_members AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_schools_select_own_admin ON public.competition_schools AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (institution_id IN (SELECT institution_id FROM public.institution_members WHERE user_id = auth.uid())));
CREATE POLICY competition_schools_insert_own_admin ON public.competition_schools AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (institution_id IN (SELECT institution_id FROM public.institution_members WHERE user_id = auth.uid())));
CREATE POLICY competition_schools_update_own_admin ON public.competition_schools AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (institution_id IN (SELECT institution_id FROM public.institution_members WHERE user_id = auth.uid()))) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (institution_id IN (SELECT institution_id FROM public.institution_members WHERE user_id = auth.uid())));
CREATE POLICY competition_schools_delete_own_admin ON public.competition_schools AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (institution_id IN (SELECT institution_id FROM public.institution_members WHERE user_id = auth.uid())));

-- messaging / study groups
CREATE POLICY study_groups_select_member_admin ON public.study_groups AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (created_by_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR (id IN (SELECT study_group_id FROM public.study_group_members WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY study_groups_insert_own_admin ON public.study_groups AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((created_by_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_groups_update_creator_admin ON public.study_groups AS PERMISSIVE FOR UPDATE TO authenticated USING ((created_by_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((created_by_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_groups_delete_creator_admin ON public.study_groups AS PERMISSIVE FOR DELETE TO authenticated USING ((created_by_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY study_group_members_select_own_admin ON public.study_group_members AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_group_members_write_admin ON public.study_group_members AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_group_members_update_admin ON public.study_group_members AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_group_members_delete_admin ON public.study_group_members AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY study_group_messages_select_member_admin ON public.study_group_messages AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR (study_group_id IN (SELECT study_group_id FROM public.study_group_members WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY study_group_messages_insert_member_admin ON public.study_group_messages AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_group_messages_update_own_admin ON public.study_group_messages AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY study_group_messages_delete_own_admin ON public.study_group_messages AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY conversations_select_member_admin ON public.conversations AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (profile_a_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR (profile_b_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())));
CREATE POLICY conversations_write_admin ON public.conversations AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY conversations_update_admin ON public.conversations AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY conversations_delete_admin ON public.conversations AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY conversation_members_select_own_admin ON public.conversation_members AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY conversation_members_write_admin ON public.conversation_members AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY conversation_members_update_admin ON public.conversation_members AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY conversation_members_delete_admin ON public.conversation_members AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY content_reports_select_own_admin ON public.content_reports AS PERMISSIVE FOR SELECT TO authenticated USING ((reporter_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY content_reports_insert_own_admin ON public.content_reports AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((reporter_profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY content_reports_update_admin ON public.content_reports AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY content_reports_delete_admin ON public.content_reports AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

-- tutor tables
CREATE POLICY tutor_profiles_select_own_admin_public ON public.tutor_profiles AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR (verification_status = 'verified'::text));
CREATE POLICY tutor_profiles_insert_own_admin ON public.tutor_profiles AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tutor_profiles_update_own_admin ON public.tutor_profiles AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tutor_profiles_delete_own_admin ON public.tutor_profiles AS PERMISSIVE FOR DELETE TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY tutor_certificates_select_own_admin ON public.tutor_certificates AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_certificates_insert_own_admin ON public.tutor_certificates AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_certificates_update_own_admin ON public.tutor_certificates AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())))) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_certificates_delete_own_admin ON public.tutor_certificates AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));

CREATE POLICY tutor_assessments_select_own_admin ON public.tutor_assessments AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_assessments_write_admin ON public.tutor_assessments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tutor_assessments_update_admin ON public.tutor_assessments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY tutor_assessments_delete_admin ON public.tutor_assessments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY tutor_rate_requests_select_own_admin ON public.tutor_rate_requests AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_rate_requests_insert_own_admin ON public.tutor_rate_requests AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_rate_requests_update_own_admin ON public.tutor_rate_requests AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())))) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));
CREATE POLICY tutor_rate_requests_delete_own_admin ON public.tutor_rate_requests AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (tutor_profile_id IN (SELECT id FROM public.tutor_profiles WHERE profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid()))));

-- ============ CATEGORY C — ADMIN/SERVICE ONLY ============
CREATE POLICY admin_role_assignments_service_only ON public.admin_role_assignments AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY admin_role_assignments_write_service_only ON public.admin_role_assignments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY admin_role_assignments_update_service_only ON public.admin_role_assignments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY admin_role_assignments_delete_service_only ON public.admin_role_assignments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY advertising_payments_select_admin_service ON public.advertising_payments AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_payments_write_service ON public.advertising_payments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_payments_update_service ON public.advertising_payments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_payments_delete_service ON public.advertising_payments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY advertising_audit_logs_service_only ON public.advertising_audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_audit_logs_write_service ON public.advertising_audit_logs AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_audit_logs_update_service ON public.advertising_audit_logs AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_audit_logs_delete_service ON public.advertising_audit_logs AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY advertising_clicks_select_admin_service ON public.advertising_clicks AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_clicks_insert_service ON public.advertising_clicks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text));
CREATE POLICY advertising_clicks_delete_service ON public.advertising_clicks AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text));

CREATE POLICY advertising_impressions_select_admin_service ON public.advertising_impressions AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_impressions_insert_service ON public.advertising_impressions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text));
CREATE POLICY advertising_impressions_delete_service ON public.advertising_impressions AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text));

CREATE POLICY advertising_placements_service_only ON public.advertising_placements AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_placements_write_service ON public.advertising_placements AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_placements_update_service ON public.advertising_placements AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_placements_delete_service ON public.advertising_placements AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY advertising_reports_service_only ON public.advertising_reports AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_reports_write_service ON public.advertising_reports AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_reports_update_service ON public.advertising_reports AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertising_reports_delete_service ON public.advertising_reports AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY advertiser_verifications_service_only ON public.advertiser_verifications AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertiser_verifications_write_service ON public.advertiser_verifications AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertiser_verifications_update_service ON public.advertiser_verifications AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY advertiser_verifications_delete_service ON public.advertiser_verifications AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_audit_logs_service_only ON public.competition_audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_audit_logs_write_service ON public.competition_audit_logs AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_audit_logs_update_service ON public.competition_audit_logs AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_audit_logs_delete_service ON public.competition_audit_logs AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_markers_service_only ON public.competition_markers AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_markers_write_service ON public.competition_markers AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_markers_update_service ON public.competition_markers AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_markers_delete_service ON public.competition_markers AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_marking_rubrics_service_only ON public.competition_marking_rubrics AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marking_rubrics_write_service ON public.competition_marking_rubrics AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marking_rubrics_update_service ON public.competition_marking_rubrics AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marking_rubrics_delete_service ON public.competition_marking_rubrics AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_marks_service_only ON public.competition_marks AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marks_write_service ON public.competition_marks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marks_update_service ON public.competition_marks AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_marks_delete_service ON public.competition_marks AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_options_service_only ON public.competition_options AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_options_write_service ON public.competition_options AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_options_update_service ON public.competition_options AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_options_delete_service ON public.competition_options AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_question_banks_service_only ON public.competition_question_banks AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_question_banks_write_service ON public.competition_question_banks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_question_banks_update_service ON public.competition_question_banks AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_question_banks_delete_service ON public.competition_question_banks AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY competition_rewards_service_only ON public.competition_rewards AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_rewards_write_service ON public.competition_rewards AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_rewards_update_service ON public.competition_rewards AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY competition_rewards_delete_service ON public.competition_rewards AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

-- institution / receipts / assignments / call_signals
CREATE POLICY institution_members_select_own_admin ON public.institution_members AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()) OR (user_id = auth.uid()));
CREATE POLICY institution_members_write_admin ON public.institution_members AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_members_update_admin ON public.institution_members AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_members_delete_admin ON public.institution_members AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY institution_representatives_service_only ON public.institution_representatives AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_representatives_write_admin ON public.institution_representatives AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_representatives_update_admin ON public.institution_representatives AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_representatives_delete_admin ON public.institution_representatives AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY institution_verifications_service_only ON public.institution_verifications AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_verifications_write_service ON public.institution_verifications AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_verifications_update_service ON public.institution_verifications AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY institution_verifications_delete_service ON public.institution_verifications AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY receipts_select_own_admin ON public.receipts AS PERMISSIVE FOR SELECT TO authenticated USING ((profile_id IN (SELECT id FROM public.profiles WHERE user_id = auth.uid())) OR ((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY receipts_write_admin ON public.receipts AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY receipts_update_admin ON public.receipts AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY receipts_delete_admin ON public.receipts AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY assignments_select_authenticated ON public.assignments AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY assignments_write_admin ON public.assignments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY assignments_update_admin ON public.assignments AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY assignments_delete_admin ON public.assignments AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

CREATE POLICY call_signals_service_only ON public.call_signals AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.role() = 'service_role'::text));
CREATE POLICY call_signals_write_service ON public.call_signals AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text));
CREATE POLICY call_signals_update_service ON public.call_signals AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text)) WITH CHECK ((auth.role() = 'service_role'::text));
CREATE POLICY call_signals_delete_service ON public.call_signals AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.role() = 'service_role'::text));

-- ============ ENABLE RLS ============
-- (execute ALTER TABLE ... ENABLE ROW LEVEL SECURITY for all 84 tables here)

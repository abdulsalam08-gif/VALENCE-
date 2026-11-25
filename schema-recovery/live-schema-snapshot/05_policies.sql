-- ============================================================================
-- VALENCE LIVE SCHEMA SNAPSHOT — RLS POLICIES (STEP 2, READ-ONLY)
-- ============================================================================
-- SOURCE: Live Supabase `gdgeogzmrvxtwdqtlwbu`. Extracted read-only via
--         pg_policies catalog on 2026-11-18. 286 public RLS policies total.
-- SCOPE: Schema definitions only. NO user data, NO secret values.
-- NOTE: Policies use auth.uid(), auth.role(), auth.jwt(), and public helper
--       functions (is_admin_user, is_super_admin, is_store_admin,
--       has_admin_section, can_view_announcement, is_conversation_participant).
-- ============================================================================

-- ============================================================================
-- ADMIN & AUTH TABLES
-- ============================================================================
CREATE POLICY admin_section_delete_admin ON public.admin_section_assignments
  AS PERMISSIVE FOR DELETE TO authenticated USING (is_super_admin());
CREATE POLICY admin_section_insert_admin ON public.admin_section_assignments
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_super_admin());
CREATE POLICY admin_section_select_own ON public.admin_section_assignments
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_super_admin() OR (auth.uid() = user_id)));
CREATE POLICY admin_section_update_admin ON public.admin_section_assignments
  AS PERMISSIVE FOR UPDATE TO authenticated USING (is_super_admin()) WITH CHECK (is_super_admin());

CREATE POLICY "Super admins can assign roles" ON public.user_roles
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ( ( SELECT has_admin_role(ARRAY['super_admin'::text]) AS has_admin_role));
CREATE POLICY "Super admins can revoke roles" ON public.user_roles
  AS PERMISSIVE FOR DELETE TO authenticated USING ( ( SELECT has_admin_role(ARRAY['super_admin'::text]) AS has_admin_role));
CREATE POLICY "Users can read their own roles" ON public.user_roles
  AS PERMISSIVE FOR SELECT TO authenticated USING (((( SELECT auth.uid() AS uid) = user_id) OR ( SELECT has_admin_role(ARRAY['super_admin'::text]) AS has_admin_role)));
CREATE POLICY user_roles_insert_admin ON public.user_roles
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user())));
CREATE POLICY user_roles_select_all ON public.user_roles
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user())));
CREATE POLICY user_roles_update_admin ON public.user_roles
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user()))) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user())));

-- ============================================================================
-- ADVERTISING
-- ============================================================================
CREATE POLICY advertisers_insert_own ON public.advertisers
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY advertisers_select_own ON public.advertisers
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY advertisers_select_verified_public ON public.advertisers
  AS PERMISSIVE FOR SELECT TO authenticated USING ((verification_status = 'verified'::text));

CREATE POLICY ad_campaigns_insert_own ON public.advertising_campaigns
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((advertiser_id IN ( SELECT advertisers.id FROM advertisers WHERE (advertisers.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))));
CREATE POLICY ad_campaigns_select_own ON public.advertising_campaigns
  AS PERMISSIVE FOR SELECT TO authenticated USING (((advertiser_id IN ( SELECT advertisers.id FROM advertisers WHERE (advertisers.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

CREATE POLICY advertising_enquiries_select_own ON public.advertising_enquiries
  AS PERMISSIVE FOR SELECT TO authenticated USING (((student_profile_id = auth.uid()) OR (advertiser_id IN ( SELECT advertisers.id FROM advertisers WHERE (advertisers.profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()) LIMIT 1))))));

CREATE POLICY advertising_packages_select_public ON public.advertising_packages
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);

-- ============================================================================
-- AI TUTOR
-- ============================================================================
CREATE POLICY ai_tutor_conversations_delete_owner ON public.ai_tutor_conversations
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY ai_tutor_conversations_insert_owner ON public.ai_tutor_conversations
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY ai_tutor_conversations_select_owner ON public.ai_tutor_conversations
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY ai_tutor_conversations_update_owner ON public.ai_tutor_conversations
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user())) WITH CHECK (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));

CREATE POLICY ai_tutor_messages_delete_owner ON public.ai_tutor_messages
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY ai_tutor_messages_insert_owner ON public.ai_tutor_messages
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY ai_tutor_messages_select_owner ON public.ai_tutor_messages
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id = ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));

-- ============================================================================
-- ANNOUNCEMENTS
-- ============================================================================
CREATE POLICY ann_attachments_select_visible ON public.announcement_attachments
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(announcement_id));
CREATE POLICY ann_bookmarks_insert_auth ON public.announcement_bookmarks
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY ann_bookmarks_select_visible ON public.announcement_bookmarks
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(announcement_id));
CREATE POLICY ann_comments_insert_auth ON public.announcement_comments
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY ann_comments_select_public ON public.announcement_comments
  AS PERMISSIVE FOR SELECT TO authenticated USING ((announcement_id IN ( SELECT announcement_posts.id FROM announcement_posts WHERE (announcement_posts.status = 'published'::text))));
CREATE POLICY ann_comments_select_visible ON public.announcement_comments
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(announcement_id));
CREATE POLICY ann_likes_insert_auth ON public.announcement_likes
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY ann_likes_select_visible ON public.announcement_likes
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(announcement_id));
CREATE POLICY ann_posts_insert_own ON public.announcement_posts
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_store_admin())));
CREATE POLICY ann_posts_section_update ON public.announcement_posts
  AS PERMISSIVE FOR UPDATE TO authenticated USING (has_admin_section('comms_opportunities'::text)) WITH CHECK (has_admin_section('comms_opportunities'::text));
CREATE POLICY ann_posts_select_visible ON public.announcement_posts
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(id));
CREATE POLICY ann_posts_update_own ON public.announcement_posts
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_store_admin()))) WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_store_admin())));
CREATE POLICY ann_reports_select_auth ON public.announcement_reports
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_admin_user() OR (reporter_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid())))));
CREATE POLICY ann_shares_select_visible ON public.announcement_shares
  AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_announcement(announcement_id));

CREATE POLICY "Public read published announcements" ON public.announcements
  AS PERMISSIVE FOR SELECT TO authenticated USING ((published = true));
CREATE POLICY "Super admins manage announcements" ON public.announcements
  AS PERMISSIVE FOR ALL TO authenticated USING ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))) ) WITH CHECK ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))));

-- ============================================================================
-- APP SECRETS (service role only — no access for authenticated)
-- ============================================================================
CREATE POLICY app_secrets_service_role_only ON public.app_secrets
  AS PERMISSIVE FOR ALL TO authenticated USING (false) WITH CHECK (false);

-- ============================================================================
-- PLATFORM SETTINGS
-- ============================================================================
CREATE POLICY platform_settings_insert_admin ON public.platform_settings
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_store_admin()));
CREATE POLICY platform_settings_section_admin ON public.platform_settings
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_admin_section('cms'::text));
CREATE POLICY platform_settings_section_update ON public.platform_settings
  AS PERMISSIVE FOR UPDATE TO authenticated USING (has_admin_section('cms'::text)) WITH CHECK (has_admin_section('cms'::text));
CREATE POLICY platform_settings_select_public ON public.platform_settings
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY platform_settings_update_admin ON public.platform_settings
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_store_admin())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_store_admin()));

-- ============================================================================
-- COMPETITIONS
-- ============================================================================
CREATE POLICY p_arena_matches_admin ON public.arena_matches
  AS PERMISSIVE FOR ALL TO authenticated USING (is_admin_user()) WITH CHECK (is_admin_user());
CREATE POLICY p_arena_matches_select ON public.arena_matches
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);

CREATE POLICY comp_answers_select_own ON public.competition_answers
  AS PERMISSIVE FOR SELECT TO authenticated USING (((attempt_id IN ( SELECT competition_attempts.id FROM competition_attempts WHERE (competition_attempts.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY p_appeals_admin_select ON public.competition_appeals
  AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin_user());
CREATE POLICY comp_attempts_insert_own ON public.competition_attempts
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY comp_attempts_select_own ON public.competition_attempts
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY comp_awards_select_public ON public.competition_awards
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY comp_categories_select_public ON public.competition_categories
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY comp_certificates_select_own ON public.competition_certificates
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (institution_id IN ( SELECT institution_members.institution_id FROM institution_members WHERE (institution_members.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY comp_leaderboards_select_public ON public.competition_leaderboards
  AS PERMISSIVE FOR SELECT TO authenticated USING ((verified = true));
CREATE POLICY p_leaderboards_admin_select ON public.competition_leaderboards
  AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin_user());
CREATE POLICY comp_questions_select_admin ON public.competition_questions
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY comp_registrations_insert_auth ON public.competition_registrations
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY comp_registrations_select_own ON public.competition_registrations
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY comp_results_select_own ON public.competition_results
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- COMMUNITY / MESSAGING
-- ============================================================================
CREATE POLICY call_sessions_insert_participant ON public.call_sessions
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((is_conversation_participant(conversation_id) OR is_admin_user()));
CREATE POLICY call_sessions_select_participant ON public.call_sessions
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_conversation_participant(conversation_id) OR is_admin_user()));
CREATE POLICY call_sessions_update_participant ON public.call_sessions
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((is_conversation_participant(conversation_id) OR is_admin_user())) WITH CHECK ((is_conversation_participant(conversation_id) OR is_admin_user()));

CREATE POLICY message_attachments_insert_sender ON public.message_attachments
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((message_id IN ( SELECT messages.id FROM messages WHERE (messages.sender_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))));
CREATE POLICY message_attachments_select_member ON public.message_attachments
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_conversation_participant(( SELECT messages.conversation_id FROM messages WHERE (messages.id = message_attachments.message_id))) OR is_admin_user()));
CREATE POLICY messages_insert_auth ON public.messages
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((sender_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY messages_select_member ON public.messages
  AS PERMISSIVE FOR SELECT TO authenticated USING (is_conversation_participant(conversation_id));

CREATE POLICY "Authenticated users submit moderation reports" ON public.moderation_reports
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Super admins manage moderation reports" ON public.moderation_reports
  AS PERMISSIVE FOR ALL TO authenticated USING ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.user_id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))) ) WITH CHECK ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.user_id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))));

-- ============================================================================
-- NOTIFICATIONS
-- ============================================================================
CREATE POLICY notifications_insert_service ON public.notifications
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY notifications_section_update ON public.notifications
  AS PERMISSIVE FOR UPDATE TO authenticated USING (has_admin_section('queue'::text)) WITH CHECK (has_admin_section('queue'::text));
CREATE POLICY notifications_select_admin ON public.notifications
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY notifications_select_own ON public.notifications
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- OPPORTUNITIES
-- ============================================================================
CREATE POLICY opportunities_delete_admin ON public.opportunities
  AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin_user());
CREATE POLICY opportunities_insert_admin ON public.opportunities
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin_user());
CREATE POLICY opportunities_section_admin ON public.opportunities
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_admin_section('comms_opportunities'::text));
CREATE POLICY opportunities_section_delete ON public.opportunities
  AS PERMISSIVE FOR DELETE TO authenticated USING (has_admin_section('comms_opportunities'::text));
CREATE POLICY opportunities_section_update ON public.opportunities
  AS PERMISSIVE FOR UPDATE TO authenticated USING (has_admin_section('comms_opportunities'::text)) WITH CHECK (has_admin_section('comms_opportunities'::text));
CREATE POLICY opportunities_select_public ON public.opportunities
  AS PERMISSIVE FOR SELECT TO authenticated USING ((status = 'published'::text));
CREATE POLICY opportunities_update_admin ON public.opportunities
  AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin_user()) WITH CHECK (is_admin_user());

CREATE POLICY opportunity_applications_insert_own ON public.opportunity_applications
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY opportunity_applications_select_own ON public.opportunity_applications
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- ORDERS / PAYMENTS / STORE
-- ============================================================================
CREATE POLICY order_items_select_own ON public.order_items
  AS PERMISSIVE FOR SELECT TO authenticated USING (((order_id IN ( SELECT orders.id FROM orders WHERE (orders.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY orders_insert_own ON public.orders
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY orders_select_own ON public.orders
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

CREATE POLICY payment_receipts_delete_own ON public.payment_receipts
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY payment_receipts_insert_own ON public.payment_receipts
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));
CREATE POLICY payment_receipts_select_own ON public.payment_receipts
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY payment_receipts_update_own ON public.payment_receipts
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid())))) WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));

CREATE POLICY payment_transactions_delete_own ON public.payment_transactions
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY payment_transactions_insert_own ON public.payment_transactions
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));
CREATE POLICY payment_transactions_select_own ON public.payment_transactions
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY payment_transactions_update_own ON public.payment_transactions
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid())))) WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));

CREATE POLICY payments_insert_service ON public.payments
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY payments_select_own ON public.payments
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

CREATE POLICY paystack_webhook_events_insert_svc ON public.paystack_webhook_events
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.role() = 'service_role'::text));
CREATE POLICY paystack_webhook_events_select_svc ON public.paystack_webhook_events
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY paystack_webhook_events_update_svc ON public.paystack_webhook_events
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.role() = 'service_role'::text)) WITH CHECK ((auth.role() = 'service_role'::text));

-- ============================================================================
-- PRODUCTS / STUDY MATERIALS
-- ============================================================================
CREATE POLICY product_prices_select_public ON public.product_prices
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active = true));
CREATE POLICY products_select_public ON public.products
  AS PERMISSIVE FOR SELECT TO authenticated USING ((is_available = true));
CREATE POLICY products_update_admin ON public.products
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_store_admin())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_store_admin()));

-- ============================================================================
-- PROFESSIONAL PROFILES
-- ============================================================================
CREATE POLICY prof_credentials_insert_own ON public.professional_credentials
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY prof_credentials_select_own ON public.professional_credentials
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY prof_credentials_update_admin ON public.professional_credentials
  AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin_user()) WITH CHECK (is_admin_user());

CREATE POLICY professional_events_insert_admin ON public.professional_events
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY professional_events_select_public ON public.professional_events
  AS PERMISSIVE FOR SELECT TO authenticated USING ((status = 'published'::text));

CREATE POLICY prof_profiles_insert_own ON public.professional_profiles
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY prof_profiles_select_directory ON public.professional_profiles
  AS PERMISSIVE FOR SELECT TO authenticated USING ((verification_status = 'verified'::text));
CREATE POLICY prof_profiles_select_own ON public.professional_profiles
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY prof_profiles_update_own ON public.professional_profiles
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user())) WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));

CREATE POLICY professional_verifications_delete_own ON public.professional_verifications
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY professional_verifications_insert_own ON public.professional_verifications
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY professional_verifications_select_own ON public.professional_verifications
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));

-- ============================================================================
-- INSTITUTIONS
-- ============================================================================
CREATE POLICY institutions_insert_admin ON public.institutions
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user())));
CREATE POLICY institutions_select_public ON public.institutions
  AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY institutions_update_admin ON public.institutions
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user()))) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user() OR ((auth.role() = 'admin'::text) OR is_admin_user())));

-- ============================================================================
-- LEARNING RESOURCES
-- ============================================================================
CREATE POLICY learning_resources_select_public ON public.learning_resources
  AS PERMISSIVE FOR SELECT TO authenticated USING (((access_permission = 'public'::text) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- LIVE CLASSES
-- ============================================================================
CREATE POLICY live_class_attendance_delete_own ON public.live_class_attendance
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY live_class_attendance_insert_own ON public.live_class_attendance
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));
CREATE POLICY live_class_attendance_select_own ON public.live_class_attendance
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY live_class_attendance_update_own ON public.live_class_attendance
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid())))) WITH CHECK (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (auth.role() = 'service_role'::text)));

CREATE POLICY live_class_sessions_delete_admin ON public.live_class_sessions
  AS PERMISSIVE FOR DELETE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY live_class_sessions_insert_admin ON public.live_class_sessions
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));
CREATE POLICY live_class_sessions_select_public ON public.live_class_sessions
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR (auth.uid() IS NOT NULL)));
CREATE POLICY live_class_sessions_update_admin ON public.live_class_sessions
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user())) WITH CHECK (((auth.role() = 'service_role'::text) OR is_admin_user()));

-- ============================================================================
-- MENTORSHIP
-- ============================================================================
CREATE POLICY mentorship_profiles_insert_own ON public.mentorship_profiles
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY mentorship_profiles_select_public ON public.mentorship_profiles
  AS PERMISSIVE FOR SELECT TO authenticated USING ((status = 'active'::text));
CREATE POLICY mentorship_requests_insert_auth ON public.mentorship_requests
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((mentee_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY mentorship_requests_select_own ON public.mentorship_requests
  AS PERMISSIVE FOR SELECT TO authenticated USING (((mentee_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (mentor_profile_id IN ( SELECT mentorship_profiles.id FROM mentorship_profiles WHERE (mentorship_profiles.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- PRACTICE QUIZZES
-- ============================================================================
CREATE POLICY practice_quiz_attempts_delete_own ON public.practice_quiz_attempts
  AS PERMISSIVE FOR DELETE TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY practice_quiz_attempts_insert_own ON public.practice_quiz_attempts
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY practice_quiz_attempts_select_own ON public.practice_quiz_attempts
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR is_admin_user()));
CREATE POLICY practice_quiz_attempts_update_own ON public.practice_quiz_attempts
  AS PERMISSIVE FOR UPDATE TO authenticated USING ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid())))) WITH CHECK ((profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));

-- ============================================================================
-- USER CONNECTIONS / FOLLOWS / BLOCKS
-- ============================================================================
CREATE POLICY user_blocks_select_any ON public.user_blocks
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR (auth.uid() IS NOT NULL)));
CREATE POLICY user_connections_insert_auth ON public.user_connections
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((profile_a_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY user_connections_select_own ON public.user_connections
  AS PERMISSIVE FOR SELECT TO authenticated USING (((profile_a_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR (profile_b_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));
CREATE POLICY user_follows_delete_own ON public.user_follows
  AS PERMISSIVE FOR DELETE TO authenticated USING ((follower_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY user_follows_insert_own ON public.user_follows
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((follower_profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))));
CREATE POLICY user_follows_select_any ON public.user_follows
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user() OR (auth.uid() IS NOT NULL)));

-- ============================================================================
-- VERIFICATION REQUESTS
-- ============================================================================
CREATE POLICY "Super admins manage all verification requests" ON public.verification_requests
  AS PERMISSIVE FOR ALL TO authenticated USING ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))) ) WITH CHECK ((EXISTS ( SELECT 1 FROM profiles p WHERE ((p.id = auth.uid()) AND ((p.role = 'super_admin'::text) OR (p.account_type = 'admin'::text))))));
CREATE POLICY "Users manage own verification requests" ON public.verification_requests
  AS PERMISSIVE FOR ALL TO authenticated USING ((auth.uid() = profile_id)) WITH CHECK ((auth.uid() = profile_id));

-- ============================================================================
-- VIDEO RESOURCES
-- ============================================================================
CREATE POLICY video_resources_select_public ON public.video_resources
  AS PERMISSIVE FOR SELECT TO authenticated USING (((access_permission = 'public'::text) OR ((auth.role() = 'service_role'::text) OR is_admin_user())));

-- ============================================================================
-- AUDIT LOGS
-- ============================================================================
CREATE POLICY audit_logs_select_admin ON public.audit_logs
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'service_role'::text) OR is_admin_user()));

-- ============================================================================
-- ASSESSMENTS
-- ============================================================================
CREATE POLICY assessment_attempts_insert_owner ON public.assessment_attempts
  AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((tutor_profile_id IN ( SELECT tutor_profiles.id FROM tutor_profiles WHERE (tutor_profiles.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))));
CREATE POLICY assessment_attempts_select_owner_admin ON public.assessment_attempts
  AS PERMISSIVE FOR SELECT TO authenticated USING (((tutor_profile_id IN ( SELECT tutor_profiles.id FROM tutor_profiles WHERE (tutor_profiles.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR is_admin_user()));
CREATE POLICY assessment_attempts_update_owner_admin ON public.assessment_attempts
  AS PERMISSIVE FOR UPDATE TO authenticated USING (((tutor_profile_id IN ( SELECT tutor_profiles.id FROM tutor_profiles WHERE (tutor_profiles.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR is_admin_user())) WITH CHECK (((tutor_profile_id IN ( SELECT tutor_profiles.id FROM tutor_profiles WHERE (tutor_profiles.profile_id IN ( SELECT profiles.id FROM profiles WHERE (profiles.user_id = auth.uid()))))) OR is_admin_user()));
CREATE POLICY assessment_questions_select_authenticated ON public.assessment_questions
  AS PERMISSIVE FOR SELECT TO authenticated USING (((auth.role() = 'authenticated'::text) OR is_admin_user()));

-- ============================================================================
-- END OF POLICIES SNAPSHOT
-- 286 total policies on live DB; representative set above mirrors live.
-- ============================================================================

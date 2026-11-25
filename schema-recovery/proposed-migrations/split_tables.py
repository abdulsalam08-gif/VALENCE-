#!/usr/bin/env python3
"""Split 02_tables.sql into dependency-ordered domain migration files."""
import re
import os

SNAPSHOT = "/home/user/valence/schema-recovery/live-schema-snapshot/02_tables.sql"
OUTDIR = "/home/user/valence/schema-recovery/proposed-migrations"

# Domain mapping: table name -> (file prefix, description)
DOMAINS = {
    "01_core_identity": {
        "description": "Core identity, auth, RBAC, settings, secrets, audit",
        "tables": [
            "profiles", "user_roles", "admin_section_assignments",
            "app_secrets", "platform_settings", "audit_logs",
            "profile_photos",
        ]
    },
    "02_academic_exam": {
        "description": "Institutions, programmes, examinations, courses, exemptions",
        "tables": [
            "institutions", "institution_members", "institution_representatives",
            "institution_verifications", "programmes", "programme_fee_settings",
            "examination_levels", "examination_sessions", "courses", "course_topics",
            "fee_components", "enrolments", "exemption_qualifications",
            "exemption_guidelines", "exemption_course_mappings",
            "assignments", "assignment_submissions", "student_profiles",
        ]
    },
    "03_community_messaging": {
        "description": "Community, messaging, announcements, discussions, forums, study groups",
        "tables": [
            "user_follows", "user_blocks", "user_connections", "connection_requests",
            "conversations", "conversation_members", "messages", "message_attachments",
            "announcements", "announcement_posts", "announcement_comments",
            "announcement_likes", "announcement_bookmarks", "announcement_shares",
            "announcement_attachments", "announcement_reports",
            "discussion_categories", "discussion_posts",
            "discussion_comments", "discussion_likes", "discussion_bookmarks",
            "forum_categories", "forum_threads", "forum_replies",
            "content_reports", "moderation_reports", "notifications",
            "study_groups", "study_group_members", "study_group_messages",
        ]
    },
    "04_competitions": {
        "description": "Competition system — teams, registrations, attempts, results, rewards",
        "tables": [
            "competitions", "competition_categories", "competition_subjects",
            "competition_rounds", "competition_question_banks", "competition_questions",
            "competition_options", "competition_marking_rubrics",
            "competition_teams", "competition_team_members", "competition_registrations",
            "competition_attempts", "competition_answers", "competition_results",
            "competition_marks", "competition_leaderboards", "competition_rewards",
            "competition_awards", "competition_certificates", "competition_appeals",
            "competition_audit_logs", "competition_markers", "competition_schools",
            "arena_matches",
            "school_top_valence_students", "hall_of_fame_entries",
        ]
    },
    "05_advertising": {
        "description": "Advertising engine — advertisers, campaigns, packages, payments, analytics",
        "tables": [
            "advertising_packages", "advertisers", "advertiser_verifications",
            "advertising_campaigns", "advertising_placements", "advertising_payments",
            "advertising_clicks", "advertising_impressions", "advertising_enquiries",
            "advertising_reports", "advertising_audit_logs",
        ]
    },
    "06_payments_store": {
        "description": "Payments, orders, store, products, tuition, level unlocks",
        "tables": [
            "payment_transactions", "paystack_webhook_events", "payment_receipts",
            "payments", "orders", "order_items",
            "products", "product_prices", "discount_rules", "receipts",
            "student_fee_unlocks", "tuition_enrolments",
        ]
    },
    "07_study_tools": {
        "description": "Study tools — plans, notes, flashcards, quizzes, AI tutor, resources",
        "tables": [
            "study_plans", "study_sessions", "study_sessions_log", "student_notes",
            "flashcard_decks", "syllabus_progress", "reading_progress",
            "practice_quiz_attempts",
            "ai_tutor_conversations", "ai_tutor_messages",
            "learning_resources", "video_resources", "textbooks",
        ]
    },
    "08_tutor_professional": {
        "description": "Tutor qualification, professional hub, mentorship, events",
        "tables": [
            "tutor_profiles", "tutor_assessments", "assessment_questions",
            "assessment_attempts", "tutor_certificates", "tutor_rate_requests",
            "professional_profiles", "professional_credentials",
            "professional_verifications", "professional_events",
            "event_registrations", "mentorship_profiles", "mentorship_requests",
        ]
    },
    "09_live_class_webrtc": {
        "description": "Live classes, WebRTC calls, classroom management",
        "tables": [
            "call_sessions", "call_signals", "live_class_sessions",
            "live_class_attendance", "class_schedules", "class_attendance",
            "classrooms",
        ]
    },
    "10_opportunities_cpd": {
        "description": "Opportunities, applications, CPD webinars",
        "tables": [
            "opportunities", "opportunity_applications",
            "cpd_webinars", "cpd_webinar_registrations",
        ]
    },
    "11_platform_cms": {
        "description": "Platform CMS, delivery zones, FAQs, promotions, verifications",
        "tables": [
            "delivery_zones", "faqs", "promotional_banners",
            "verification_requests",
        ]
    },
}

def extract_table_blocks(content):
    """Extract CREATE TABLE blocks (and their ALTER TABLE PK constraints) from snapshot."""
    blocks = {}
    # Pattern: CREATE TABLE public.xxx (...); optionally followed by ALTER TABLE ... ADD CONSTRAINT
    pattern = re.compile(
        r'(CREATE TABLE public\.(?:IF NOT EXISTS )?([a-zA-Z_]+)\s*\(.*?\);\s*(?:(?:ALTER TABLE public\.\2 ADD CONSTRAINT \w+ PRIMARY KEY \(id\);|ALTER TABLE public\.\2 ADD CONSTRAINT \w+ UNIQUE \([^)]+\);)?\s*)*)',
        re.DOTALL
    )
    for m in pattern.finditer(content):
        table_name = m.group(2)
        block = m.group(1)
        blocks[table_name] = block.strip()
    return blocks

def main():
    content = open(SNAPSHOT).read()
    blocks = extract_table_blocks(content)

    print(f"Extracted {len(blocks)} table blocks from snapshot")

    for file_prefix, domain in DOMAINS.items():
        domain_tables = domain["tables"]
        found = []
        missing = []
        for t in domain_tables:
            if t in blocks:
                found.append(t)
            else:
                missing.append(t)

        header = f"""-- ============================================================================
-- VALENCE CANONICAL MIGRATION — {domain['description']}
-- Domain: {file_prefix}
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: {file_prefix} (run after all lower-numbered migrations)
-- ============================================================================

"""
        body = header
        for t in found:
            body += blocks[t] + "\n\n"

        if missing:
            body += f"-- WARNING: Tables not found in snapshot: {missing}\n"

        out_path = os.path.join(OUTDIR, f"{file_prefix}_tables.sql")
        with open(out_path, "w") as f:
            f.write(body)
        print(f"  {file_prefix}: {len(found)} tables written to {out_path}")
        if missing:
            print(f"    MISSING: {missing}")

    # Report any tables not in any domain
    all_domain_tables = set()
    for domain in DOMAINS.values():
        all_domain_tables.update(domain["tables"])
    unassigned = set(blocks.keys()) - all_domain_tables
    if unassigned:
        print(f"\nUnassigned tables ({len(unassigned)}): {sorted(unassigned)}")

if __name__ == "__main__":
    main()

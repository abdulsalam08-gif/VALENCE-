# PHASE 3L — AI AND STUDY TOOLS

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## Test Matrix

| ID | Module | Scenario | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|
| AI-01 | AI tutor | chat_ai_tutor | AI response | **AI tutor NOT configured** — `app_secrets` has no `openai_api_key`; function returns "The AI Accounting Tutor is not configured yet." | BLOCKED | app_secrets query |
| AI-02 | AI tutor | Quota enforcement | daily quota | `ai_tutor_daily_quota` secret (default 30) + message counting logic present | INSPECTED | function body |
| AI-03 | AI tutor | OpenAI call | gpt-4o-mini call | `net.http_post` to api.openai.com with Bearer key from app_secrets | INSPECTED | function body |
| AI-04 | AI tutor | Conversation/message storage | persisted | `ai_tutor_conversations`/`ai_tutor_messages` tables + owner RLS | INSPECTED | tables + RLS |
| AI-05 | AI tutor RLS | Access control | owner-only | `ai_tutor_*_owner` RLS (profile_id = own) | PASS (RLS) | pg_policies |
| AI-06 | Study assistance | Study tools | tools available | `studyTools.js` (395 lines), StudyToolsPage | INSPECTED | inventory |
| AI-07 | Quizzes/assessments | Assessment tools | quizzes work | assessment_questions/attempts tables + RPCs | INSPECTED | inventory |
| AI-08 | Exam tools | Exam schedule | exam tools | `examSchedule.js` + exam tables | INSPECTED | inventory |
| AI-09 | API creds | AI key present | key configured | **No AI API key** in Supabase secrets OR app_secrets | BLOCKED | list_secrets + app_secrets |
| AI-10 | Key exposure | No keys exposed | keys not leaked | No keys reported in this report; key values not recorded | PASS (constraint) | — |

## Key finding
**The AI Accounting Tutor is NOT operational.** The `chat_ai_tutor` RPC reads `openai_api_key` from the `app_secrets` table; that key is absent (only `paystack_secret_key` exists). The function explicitly returns "The AI Accounting Tutor is not configured yet." No AI API key is present in Supabase secrets either. Per constraints, this is honestly documented — the AI tutor is **not** claimed to be operational.

## Summary
- **BLOCKED:** AI-01, AI-09 (AI tutor not configured — no OpenAI key).
- **PASS:** AI-05 (RLS), AI-10 (no key exposure).
- **INSPECTED:** AI-02–AI-04, AI-06–AI-08 (logic/tables/tools implemented; AI creds unavailable).
- To make the AI tutor operational, an operator must set `openai_api_key` in `app_secrets`. No keys were exposed.

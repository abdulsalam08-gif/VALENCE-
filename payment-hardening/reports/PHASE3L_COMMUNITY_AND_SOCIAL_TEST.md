# PHASE 3L — COMMUNITY AND SOCIAL TEST

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## Test Matrix

| ID | Module | Scenario | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|
| C-01 | Feed | Community feed read | posts readable | `community.js` client + community tables present; announcement_posts REST 200 (public) | PASS (read) | REST + inventory |
| C-02 | Posts | Create post | post created | RPCs/tables present; needs auth.uid() | INSPECTED | inventory |
| C-03 | Comments | Comment | comment created | comment RPCs/tables present | INSPECTED | inventory |
| C-04 | Likes | Toggle like | like toggled | `announcement_likes` table + RPCs | INSPECTED | inventory |
| C-05 | Communities | Membership | join/view | community tables present | INSPECTED | inventory |
| C-06 | Messaging | send_message | message sent | `send_message` RPC present | INSPECTED | signature |
| C-07 | Messaging RLS | Read messages | participant only | `messages_select_member` = `is_conversation_participant(conversation_id)` | PASS (RLS) | pg_policies |
| C-08 | Conversations RLS | Conversation access | member/admin | `conversations_select_member_admin` (own profile_a/b or admin) | PASS (RLS) | pg_policies |
| C-09 | Notifications | Notifications | panel works | `NotificationsPanel` component present | INSPECTED | component |
| C-10 | Attachments | Message/post attachments | upload | `message-attachments` bucket provisioned (private, 25MB) | INSPECTED | bucket |
| C-11 | Blocking/reporting | toggle_block/report_content | blocked/reported | RPCs present | INSPECTED | signatures |
| C-12 | Moderation | Admin moderation | admin can moderate | `ModerationAdmin` component + moderation RPCs/tables | INSPECTED | inventory |

## Summary
- **PASS:** C-01 (feed read), C-07 (messages RLS), C-08 (conversations RLS).
- **INSPECTED:** C-02–C-06, C-09–C-12 — RPCs/tables/components implemented; user-session writes blocked by auth config.
- RLS for messaging is correctly participant-scoped. No public exposure of sensitive data. Attachment bucket provisioned and private.

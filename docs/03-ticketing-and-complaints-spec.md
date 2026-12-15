# Unified Ticketing, Support & Complaints Spec

One unified ticketing engine handles **Tenant → Owner maintenance**, **User → Platform Support**, and **Trust & Safety Complaints**, across **in-app, WhatsApp, email, and phone** channels.

---

## 1. Ticket Types & Routing

| `ticket_type` | Primary Categories | Default Assignee | Escalation Target |
|---|---|---|---|
| `tenant_to_owner` | `plumbing`, `electricity`, `wifi`, `appliances`, `food`, `cleanliness`, `rent_dispute`, `house_rules` | Property Owner / PG Operator / Warden | Platform Support (`staff_support_agent`) if SLA breaches |
| `platform_support` | `payments`, `booking_issue`, `kyc_issue`, `account_issue`, `general_help` | `staff_support_agent` (or `staff_finance` for payment disputes) | `super_admin` / Senior Lead |
| `complaint` | `fake_listing`, `owner_misconduct`, `tenant_misconduct`, `guest_misconduct`, `safety_hazard`, `harassment` | `staff_complaints_manager` | `super_admin` |

---

## 2. State Machine & SLA Rules

```text
  [open] ──(owner/staff picks up)──> [in_progress] ──(needs info)──> [waiting_on_requester]
    │                                      │                                  │
    │ (SLA breached / manual)              │ (SLA breached)                   │ (requester replies)
    ▼                                      ▼                                  ▼
  [escalated] <────────────────────────────┘                           [in_progress]
    │
    └──(issue fixed / action taken)──> [resolved] ──(auto-close 72h or user confirms)──> [closed]
                                           │
                                           └──(requester reopens within 72h)──> [in_progress]
```

### Default SLA Policies (`sla_policies`)

| Ticket Type | Priority | First Response SLA | Resolution SLA | Auto-Escalate To |
|---|---|---|---|---|
| `tenant_to_owner` | `urgent` (e.g., water/power outage, lock/safety) | 2 hours | 12 hours | `staff_support_agent` |
| `tenant_to_owner` | `high` (e.g., wifi, plumbing leak) | 6 hours | 24 hours | `staff_support_agent` |
| `tenant_to_owner` | `normal` (e.g., cleaning, food feedback) | 12 hours | 48 hours | `staff_support_agent` |
| `platform_support` | `urgent` / `high` | 1 hour / 4 hours | 8 hours / 24 hours | `super_admin` |
| `complaint` | `urgent` (safety/harassment) | 30 minutes | 6 hours | `super_admin` |
| `complaint` | `normal` / `high` | 4 hours | 24 hours | `super_admin` |

**Auto-Escalation Worker (Cron every 10 min):**
1. Finds tickets where `status in ('open', 'in_progress')` AND `first_responded_at is null` AND `first_response_due_at < now()` (or `resolution_due_at < now()`).
2. Increments `escalation_level`, sets `status = 'escalated'`, inserts a row into `ticket_escalations`, and notifies the escalation role + property owner.

---

## 3. Omnichannel Ingestion

Every inbound message enters the same `tickets` / `ticket_comments` pipeline:

| Channel | Ingestion Mechanism | Thread Deduplication |
|---|---|---|
| `in_app` | Direct API call from Web / Flutter app | Native `ticket_id` |
| `whatsapp` | WhatsApp Business API webhook → match phone to `profiles` → append to open ticket or create new | `external_thread_id` / active open ticket within 24h |
| `email` | Support inbox webhook (Resend/Postmark/SES) → parse `Reply-To` ticket code `[TKT-1042]` | `ticket_number` in subject + `Message-ID` |
| `phone` | Support agent call-log form or IVR/telephony webhook | `external_thread_id` (call SID) |

---

## 4. AI Layer Integration Points

1. **FAQ Deflection (Pre-Ticket):** Chatbot answers common questions (rent due date, Wi-Fi password, notice period from `property_rules`, refund rules) before creating a ticket; logs `ai_resolved_without_human = true` if resolved.
2. **Auto-Triage:** On ticket creation, AI predicts `ai_category`, `ai_priority_suggestion` (e.g. "no water since morning" → `urgent`), and `ai_confidence`.
3. **Thread Summarization:** When a ticket has > 5 comments or is escalated, AI updates `tickets.ai_summary` so support staff get instant context.
4. **Draft Replies:** AI writes `tickets.ai_suggested_reply` for staff/owners to review, edit, and send with one click (never auto-sends refunds, suspensions, or legal commitments).

---

## 5. Trust & Safety Moderation (`moderation_actions`)

Authorized `staff_complaints_manager` or `super_admin` can execute auditable actions directly from a `complaint` ticket:
- `warning`: Moves target user `profiles.status` to `warned` and sends notice.
- `hide_listing`: Sets `properties.verification_status = 'hidden'` and `is_listed_public = false`.
- `suspend_account`: Sets `profiles.status = 'suspended'`, `suspended_until`, and `suspended_reason`.
- Every action writes both `moderation_actions` and `audit_logs`.

---

## 6. Table Reference (`0003_ticketing_complaints.sql`)

| Table | Purpose |
|---|---|
| `sla_policies` | Configurable response/resolution SLA minutes & escalation targets |
| `tickets` | Unified ticket header, channel metadata, SLA timestamps & AI fields |
| `ticket_comments` | Conversation thread + staff-only internal notes (`is_internal = true`) |
| `ticket_attachments` | Photos/videos/docs uploaded by tenant, owner, or staff |
| `ticket_escalations` | History of SLA breaches & manual escalations |
| `moderation_actions` | Warnings, listing hides, and account suspensions tied to complaints |

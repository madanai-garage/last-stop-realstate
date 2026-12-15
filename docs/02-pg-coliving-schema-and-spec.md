# PG / Co-Living Domain Spec & Database Schema

Covers **Phase 1–2** core inventory, house rules ("MyRules"), tenant KYC onboarding, agreements, and rent/deposit billing.

---

## 1. Domain Hierarchy

```text
Property (PG / Co-living / Rental Building)
 ├── property_memberships (Owner, Operator, Warden, Caretaker, Accountant)
 ├── property_rules       (Curfew, visitors, food, notice period, custom rules)
 └── Floors
      └── Rooms           (Sharing type, amenities, base rent, deposit)
           └── Beds       (Bed code e.g. 201-A, occupancy status)
                └── Tenancies (Active / Notice / Moved Out)
                     ├── tenant_kyc        (Private encrypted docs, masked IDs)
                     ├── rental_agreements (Immutable rules snapshot + e-sign)
                     └── invoices -> invoice_line_items -> payments -> payment_reminders
```

---

## 2. Core Business Rules & Invariants

1. **Integer Currency (`_paise`):** All monetary columns store integer paise (`bigint`, INR × 100) to avoid floating-point rounding errors in rent proration, GST, and deposit settlements.
2. **Single Active Tenancy Per Bed:** Enforced at the database level via a partial unique index (`unique (bed_id) where status in ('onboarding', 'active', 'notice_given')`). A bed cannot be double-allocated.
3. **Immutable Rules Snapshot in Agreements:** When a tenancy starts, `property_rules` are copied into `rental_agreements.rules_snapshot`. If an operator later edits curfew or notice rules, existing active contracts remain auditable.
4. **KYC Data Isolation & Masking:**
   - Never store full unmasked Aadhaar numbers in plaintext columns. Store `masked_doc_number` (e.g., `XXXX-XXXX-1234`) and DigiLocker/KYC provider reference IDs.
   - Store KYC files in a **private** object bucket; serve only short-lived signed URLs after logging to `audit_logs`.
   - Postgres RLS ensures Tenant A cannot read Tenant B's profile, KYC, agreement, or invoices.
5. **Payment Webhook Idempotency:** Every payment gateway capture uses `gateway_payment_id` / `idempotency_key` uniqueness so retried webhooks never double-credit an invoice.

---

## 3. Table Reference (`0002_pg_coliving_domain.sql`)

| Table | Purpose | Key Columns |
|---|---|---|
| `properties` | Root building/PG/rental entity | `id`, `name`, `property_type`, `gender_policy`, `city`, `locality`, `lat`, `lng`, `verification_status`, `is_listed_public` |
| `property_memberships` | Scoped access for owners & PG staff | `property_id`, `user_id`, `member_role`, `is_active` |
| `property_rules` | Structured + custom house rules | `property_id`, `gate_closing_time`, `visitors_policy`, `smoking_allowed`, `alcohol_allowed`, `notice_period_days`, `lock_in_months`, `food_included`, `custom_rules` |
| `floors` | Building floor grouping | `id`, `property_id`, `floor_number`, `label` |
| `rooms` | Rentable room units | `id`, `property_id`, `floor_id`, `room_number`, `sharing_type`, `capacity`, `base_rent_paise`, `default_deposit_paise`, `amenities` |
| `beds` | Individual bed slots in a room | `id`, `room_id`, `property_id`, `bed_code`, `rent_override_paise`, `occupancy_status` |
| `tenancies` | Tenant-to-bed/room lease lifecycle | `id`, `property_id`, `room_id`, `bed_id`, `tenant_id`, `move_in_date`, `monthly_rent_paise`, `security_deposit_paise`, `status` |
| `tenant_kyc` | KYC verification docs & status | `id`, `tenant_id`, `tenancy_id`, `doc_type`, `masked_doc_number`, `storage_path`, `verification_status`, `provider_ref` |
| `rental_agreements` | Lease & e-sign tracking | `id`, `tenancy_id`, `rules_snapshot`, `esign_status`, `signed_pdf_path`, `signed_at` |
| `invoices` | Monthly rent, deposit, utility bills | `id`, `tenancy_id`, `property_id`, `tenant_id`, `invoice_number`, `due_date`, `total_paise`, `paid_paise`, `status` |
| `invoice_line_items` | Itemized invoice rows | `id`, `invoice_id`, `item_type`, `description`, `amount_paise` |
| `payments` | Online gateway & offline receipts | `id`, `invoice_id`, `tenant_id`, `amount_paise`, `mode`, `status`, `gateway_payment_id`, `idempotency_key` |
| `payment_reminders` | Scheduled WhatsApp/SMS/push nudges | `id`, `invoice_id`, `channel`, `scheduled_for`, `sent_at`, `delivery_status` |

---

## 4. Role-Wise Key Flows

### PG Operator / Property Owner
1. **Property Setup:** Create Property → Configure `property_rules` → Bulk-add Floors → Rooms → Beds → Upload photos → Submit for `pending_review`.
2. **Tenant Onboarding:** Select `vacant` bed → Enter tenant phone/email, rent, deposit, move-in date → System creates `tenancy` (`onboarding`), marks bed `reserved`, sends OTP/app invite to tenant → Tenant uploads KYC & signs agreement → Operator/verifier marks KYC `verified` → Bed flips to `occupied`, tenancy flips to `active`.
3. **Monthly Billing:** Cron generates `invoices` on `billing_day_of_month - 3 days` → WhatsApp/SMS reminders fire before due date, on due date, and overdue → Operator can also record verified cash/UPI offline payments.
4. **Move-Out & Deposit Settlement:** Tenant submits notice (`notice_given`) → At move-out, operator creates settlement line items (unpaid rent, damages, cleaning) → Net deposit refund recorded → Bed flips to `vacant` (or `maintenance`).

### Tenant
1. **Onboarding:** Accept invite via OTP → Upload ID/selfie/employment/student proof → Review `property_rules` snapshot → E-sign agreement.
2. **Stay & Payments:** View monthly itemized invoice → Pay via UPI/Card/Netbanking → Receive instant receipt → View agreement & house rules anytime.
3. **Move-Out:** Click "Give Notice" inside app (auto-validates against `notice_period_days`) → Track deposit refund status.

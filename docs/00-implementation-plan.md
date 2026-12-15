# Master Implementation Plan & Architecture

## 1. Core Architectural Principles

- **Modular Monolith, Single Codebase:** Avoid microservices. Keep domain modules (`auth_rbac`, `listings`, `pg_ops`, `billing`, `ticketing`, `ai_services`) cleanly separated inside one repository and one PostgreSQL database.
- **Database-Enforced Security (RLS + RBAC):** Because the platform handles tenant KYC documents and payment records, authorization must be enforced at **both** the API/service layer and PostgreSQL Row-Level Security (RLS) so Tenant A can never access Tenant B's records or KYC files.
- **Buy/License Regulated Plumbing:** Use licensed providers for payments (Razorpay/Cashfree), KYC (DigiLocker/Aadhaar verification partners), e-sign, SMS OTP, and WhatsApp Business API.
- **Single-Operator Ready:** Every operational workflow (listing verification, staff role management, ticket triage, complaint moderation, payouts, rent reminders) runs through the Admin Panel without direct database edits.

## 2. Recommended Tech Stack

| Layer | Choice | Why |
|---|---|---|
| Web (Public + Owner/Admin/Tenant Dashboards) | Next.js (TypeScript) on Vercel | Fast SSR/SEO for listings + unified React dashboards |
| Mobile (Android + iOS) | Flutter | Single codebase for tenants, guests, and owners on the go |
| Database & Auth | Supabase (PostgreSQL + Auth + Storage + Realtime) | OTP auth, Postgres RLS, file buckets, and realtime ticket chat out of the box |
| Media & KYC Storage | Private encrypted bucket (KYC/agreements) + CDN/R2 (listing photos) | Strict separation between public listing assets and PII |
| Observability & Backups | Sentry + Uptime monitor + Daily automated Postgres backups | Mandatory before onboarding paying users |

## 3. Phased Delivery Roadmap

### Phase 0: Planning & Compliance (Weeks 1–3)
- Select launch city, micro-market, and initial vertical (recommended: PG/co-living management + rental listings in one Bangalore area).
- Interview 30 PG owners and 30 tenants; validate billing, deposit, rules, and complaint pain points.
- Finalize role-wise product specs and PostgreSQL schema (`docs/01`–`03`, `supabase/migrations/0001`–`0004`).
- Incorporate entity, GST, domain; apply for payment gateway and WhatsApp Business API.

### Phase 1: Foundation (Weeks 4–8)
- OTP login, multi-role user model, dynamic `roles` / `permissions` tables, and staff management UI.
- Property & listing creation with image upload and verification status workflow.
- Search, filters, and map view.
- Web app shell (Next.js) and mobile shell (Flutter) connected to staging.

### Phase 2: PG / Co-living Management + Ticketing (Weeks 9–16)
- `Property -> Floor -> Room -> Bed` inventory structure and house-rules configuration ("MyRules").
- Tenant onboarding with KYC upload/verification and rental agreement tracking.
- Automated monthly rent, utility/food add-ons, security deposit ledger, payment gateway integration, and WhatsApp/SMS reminders.
- Unified ticketing & complaint engine with SLA timers and auto-escalation.
- Owner and tenant dashboards; closed beta with 10–20 PGs.

### Phase 3: Marketplace Launch (Weeks 17–24)
- Public listings for PG, co-living, and long-term rentals.
- Enquiry, visit scheduling, masked calling/in-app chat.
- Staff-verified listing badge workflow.
- AI natural-language search, auto-generated listing descriptions, photo quality/duplicate checks, and AI support triage.
- Public launch in the initial micro-market.

### Phase 4: Sale & Land Listings (Months 7–8)
- Sale/land listing schemas, RERA compliance fields, owner vs. agent flags, and lead pipeline.

### Phase 5: Short Stays / Airbnb-Style (Months 9–12)
- Date-based availability calendar, dynamic nightly pricing, booking engine, cancellation/refund rules, split host payouts, and two-way reviews.

### Phase 6: Hotels & Resorts (Months 12–18)
- Room types, pooled inventory, front-desk/housekeeping boards, GST tax invoicing, and third-party channel manager API integration.

## 4. Engineering Safety & AI Build Guardrails

1. **Module-by-Module Delivery:** Implement one spec and one vertical slice at a time on a Git-tracked repo.
2. **Mandatory Automated Tests in CI:** Every PR must pass tests covering RBAC permission checks, cross-tenant isolation, rent/deposit/proration math, SLA escalation transitions, and payment webhook signature verification + idempotency.
3. **Staging Isolation:** Never run AI-generated migrations or payment tests against production data.
4. **Pre-Launch Security Audit:** Engage a part-time senior engineer / security reviewer before beta/public launch to audit auth/OTP flows, RLS policies, signed URL access for KYC docs, file upload validation, and webhook handlers.

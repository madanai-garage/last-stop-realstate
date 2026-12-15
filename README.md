# startup-myrules-mystay-myhouse

Single-operator, AI-accelerated platform for **PG / co-living management, rental & sale listings, short stays, and hospitality**, built as a modular monolith with unified RBAC, integrated property/bed operations, and an omnichannel ticketing & trust engine.

## Repository Structure

```text
startup-myrules-mystay-myhouse/
├── docs/                                # Phase 0 specs & master implementation plan
├── supabase/migrations/                 # Postgres + RLS migrations (0001-0004)
├── src/
│   ├── app/                             # Next.js App Router pages & API routes
│   ├── components/                      # Shared UI components
│   ├── lib/supabase/                    # Browser, SSR, and server-admin clients
│   └── modules/
│       ├── auth-rbac/                   # Role catalog, permission evaluator & API guard
│       ├── pg-ops/                      # Rent proration & deposit settlement math
│       └── ticketing/                   # SLA deadlines & escalation evaluation
└── tests/                               # Vitest unit tests (RBAC, rent math, SLA)
```

## Quick Start (Local Development)

1. Copy `.env.example` to `.env.local` and fill in your staging Supabase keys.
2. Run the Next.js dev server:

```bash
npm run dev
```

3. Run unit tests, typecheck, and production build:

```bash
npm test
npm run typecheck
npm run build
```

## Recommended Target Stack (Modular Monolith)

- **Web (Public Site + Dashboards):** Next.js (App Router, TypeScript) hosted on Vercel
- **Mobile (Android + iOS):** Flutter (single codebase)
- **Backend & Database:** PostgreSQL (Supabase for Auth/OTP, Postgres + RLS, Storage, Realtime) + modular API layer
- **Object Storage:** Supabase Storage / Cloudflare R2 / S3 (KYC docs in private encrypted buckets; listing photos in public CDN bucket)
- **External Providers (Phase 0–2):** Razorpay/Cashfree (payments + webhooks), WhatsApp Business API, SMS OTP, DigiLocker/KYC, E-Sign

## Immediate Next Steps (Phase 0)

1. Finalize launch city, micro-market (e.g., 1 Bangalore corridor), and initial vertical (PG/co-living + rentals).
2. Review and lock the specs in `docs/` (`01` through `03`) against insights from 30 PG owner + 30 tenant interviews.
3. Apply for Razorpay/Cashfree merchant account, WhatsApp Business API, GST, and domain registration.
4. Provision staging & production Supabase projects and apply `supabase/migrations/0001`–`0004`.
5. Scaffold the Next.js web app and CI pipeline (automated tests for RBAC, tenant isolation, rent math, and payment webhooks).

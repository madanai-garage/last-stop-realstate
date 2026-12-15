# Roles & Permissions Matrix (RBAC + Resource Scoping)

## 1. Design Principles

1. **Single Identity, Multi-Role:** One phone/email login (`auth.users` + `public.profiles`) can hold one or more roles via `user_roles`.
2. **Database-Driven Permissions:** All role-to-action mappings live in `roles`, `permissions`, and `role_permissions`. Super Admin can create new staff roles or toggle permissions from the Admin UI without code deployments.
3. **Permission + Scope (Defense in Depth):** A permission key grants *what* an actor can do; resource ownership/membership grants *which* records they can touch (enforced in both API middleware and PostgreSQL RLS).
   - **Global scope:** Super Admin & authorized Staff roles (read/act across platform within their module).
   - **Property scope (`property_memberships`):** Property Owners, PG Operators, and delegated managers/wardens only access properties they own or are assigned to.
   - **Self scope:** Tenants, Guests, and Buyers only access their own KYC, agreements, invoices, bookings, and tickets.
4. **Immutable Audit Trail:** Sensitive actions (role changes, staff creation, KYC access/verification, payout release, listing suspension, account suspension) write to `audit_logs`.

---

## 2. Role Catalog

| Role Slug | Category | Description |
|---|---|---|
| `super_admin` | Platform | Founder/operator. Full unrestricted access across all modules, payouts, staff, and RBAC config. |
| `staff_support_agent` | Staff | Handles user-to-platform support tickets, escalated tenant-owner tickets, and visit/booking assistance. |
| `staff_listing_verifier` | Staff | Reviews submitted listings, verifies ownership/photos/RERA docs, approves or rejects "Verified" badges. |
| `staff_sales_onboarding` | Staff | Assists new PG operators, owners, and hosts with onboarding, catalog setup, and lead follow-ups. |
| `staff_finance` | Staff | Reconciles rent/booking settlements, GST invoices, refunds, and host payouts (cannot alter RBAC/suspend users). |
| `staff_complaints_manager` | Staff | Trust & Safety lead. Investigates complaints against owners/tenants/listings; issues warnings, hides listings, or suspends accounts. |
| `property_owner` | Supply | Lists rent/sale/land properties, manages tenants/leads, collects rent, responds to tenant tickets. |
| `pg_operator` | Supply | Manages PG/co-living hierarchy (properties → floors → rooms → beds), house rules, tenant KYC, billing, and tickets. |
| `hotel_host` | Supply | Manages hotel/resort/Airbnb-style room types, availability calendars, dynamic rates, bookings, and guest issues. |
| `tenant` | Demand | Searches PG/rentals, completes KYC, signs agreements, pays rent/deposits, raises maintenance/support tickets. |
| `guest` | Demand | Searches short stays/hotels, books, pays, leaves reviews, raises stay issues. |
| `buyer` | Demand | Searches sale & land listings, schedules visits, submits purchase enquiries. |

---

## 3. Granular Permission Keys & Role Matrix

Legend: `G` = Global scope, `P` = Assigned/Owned Property scope, `O` = Own/Self scope, `—` = Denied.

### A. Admin, Staff & Security
| Permission Key | Super Admin | Support Agent | Listing Verifier | Sales / Onboarding | Finance | Complaints Mgr | Supply (Owner/PG/Host) | Demand (Tenant/Guest/Buyer) |
|---|---|---|---|---|---|---|---|---|
| `admin:roles:manage` | G | — | — | — | — | — | — | — |
| `admin:staff:manage` | G | — | — | — | — | — | — | — |
| `admin:settings:manage` | G | — | — | — | — | — | — | — |
| `admin:audit:read` | G | — | — | — | G (finance) | G (safety) | — | — |
| `users:account:read_any` | G | G | G | G | G | G | — | — |
| `users:account:suspend` | G | — | — | — | — | G | — | — |
| `users:kyc:read_any` | G | — | G | — | — | G | P (own tenants) | O (self) |
| `users:kyc:verify` | G | — | G | — | — | — | P (initial check) | — |

### B. Listings, Verification & Marketplace
| Permission Key | Super Admin | Support Agent | Listing Verifier | Sales / Onboarding | Finance | Complaints Mgr | Property Owner | PG Operator | Hotel Host | Demand |
|---|---|---|---|---|---|---|---|---|---|---|
| `listings:public:search` | G | G | G | G | G | G | G | G | G | G |
| `listings:own:create` | G | — | — | G (assist) | — | — | P | P | P | — |
| `listings:own:update` | G | — | — | G (drafts) | — | — | P | P | P | — |
| `listings:any:verify` | G | — | G | — | — | — | — | — | — | — |
| `listings:any:hide` | G | — | G | — | — | G | — | — | — | — |
| `sales:enquiry:create` | G | — | — | — | — | — | — | — | — | O (Buyer/Tenant) |
| `sales:lead:manage_own` | G | — | — | G (assist) | — | — | P | P | — | — |

### C. PG / Co-living Operations & Tenancy
| Permission Key | Super Admin | Support Agent | Listing Verifier | Sales / Onboarding | Finance | Complaints Mgr | Property Owner | PG Operator | Tenant |
|---|---|---|---|---|---|---|---|---|---|
| `pg:property:manage_own` | G | — | — | G (assist) | — | — | P | P | — |
| `pg:inventory:manage_own` | G | — | — | G (assist) | — | — | P | P | — |
| `pg:rules:manage_own` | G | — | — | — | — | — | P | P | — |
| `pg:tenant:onboard_own` | G | — | — | — | — | — | P | P | — |
| `pg:agreement:manage_own` | G | — | — | — | — | — | P | P | O (read/sign) |

### D. Billing, Rent, Deposits & Payouts
| Permission Key | Super Admin | Support Agent | Listing Verifier | Sales / Onboarding | Finance | Complaints Mgr | Supply (Owner/PG/Host) | Tenant / Guest |
|---|---|---|---|---|---|---|---|---|
| `billing:invoice:create_own` | G | — | — | — | G | — | P | — |
| `billing:invoice:read` | G | G (support ref) | — | — | G | — | P | O |
| `billing:payment:pay` | G | — | — | — | — | — | — | O |
| `billing:payment:record_offline` | G | — | — | — | G | — | P | — |
| `billing:refund:approve` | G | — | — | — | G | — | P (partial/deposit) | — |
| `billing:payout:manage` | G | — | — | — | G | — | O (view own) | — |
| `billing:reports:read` | G | — | — | — | G | — | P (own) | — |

### E. Ticketing, Support & Complaints
| Permission Key | Super Admin | Support Agent | Listing Verifier | Sales / Onboarding | Finance | Complaints Mgr | Supply (Owner/PG/Host) | Demand (Tenant/Guest/Buyer) |
|---|---|---|---|---|---|---|---|---|
| `tickets:tenant_owner:create` | G | — | — | — | — | — | — | O (Tenant) |
| `tickets:tenant_owner:respond` | G | G (escalated) | — | — | — | G | P | O (comment/reopen) |
| `tickets:support:create` | G | G | G | G | G | G | O | O |
| `tickets:support:manage_any` | G | G | — | — | G (billing only) | G | — | — |
| `complaints:create` | G | — | — | — | — | — | O | O |
| `complaints:moderate_any` | G | — | — | — | — | G | — | — |

### F. Short Stays & Hotels (Phases 5–6)
| Permission Key | Super Admin | Support Agent | Finance | Complaints Mgr | Hotel Host | Guest |
|---|---|---|---|---|---|---|
| `stays:calendar:manage_own` | G | — | — | — | P | — |
| `stays:booking:create` | G | — | — | — | — | O |
| `stays:booking:manage_own` | G | G (support) | — | — | P | O (cancel own) |
| `hotels:housekeeping:manage_own` | G | — | — | — | P | — |

---

## 4. Delegated Property Staff (`property_memberships`)

A PG Operator or Property Owner may have a caretaker, warden, or accountant. Rather than creating global platform staff roles for them, `property_memberships` assigns property-scoped sub-roles (`owner`, `operator`, `warden`, `caretaker`, `accountant`) tied to specific `property_id`s.

---

## 5. Implementation Checklist for Security Review

- [ ] Every API route checks `requirePermission(permissionKey, resourceScope)`.
- [ ] Postgres RLS is enabled on **every** user, KYC, tenancy, invoice, payment, and ticket table (`FORCE ROW LEVEL SECURITY`).
- [ ] KYC document URLs expire in <= 5 minutes and access is logged to `audit_logs`.
- [ ] Staff accounts cannot self-escalate permissions; only `super_admin` can assign `is_staff_role = true` roles or edit `role_permissions`.

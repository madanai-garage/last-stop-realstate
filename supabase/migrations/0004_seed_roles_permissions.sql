-- 0004_seed_roles_permissions.sql
-- Seed built-in platform, staff, supply, and demand roles, granular permissions, and mappings.

-- ============================================================================
-- 1. ROLES
-- ============================================================================
insert into public.roles (slug, name, description, is_system, is_staff_role)
values
  ('super_admin', 'Super Admin', 'Full platform control across all modules, users, payouts, and RBAC.', true, true),
  ('staff_support_agent', 'Support Agent', 'Handles platform support tickets and escalated tenant-owner issues.', true, true),
  ('staff_listing_verifier', 'Listing Verifier', 'Verifies property details, photos, RERA docs, and grants Verified badges.', true, true),
  ('staff_sales_onboarding', 'Sales & Onboarding', 'Assists owners and PG operators with listing and inventory onboarding.', true, true),
  ('staff_finance', 'Finance', 'Reconciles rent, deposits, payouts, refunds, and GST invoices.', true, true),
  ('staff_complaints_manager', 'Complaints Manager', 'Trust & Safety moderator handling abuse, fake listings, and suspensions.', true, true),
  ('property_owner', 'Property Owner / Landlord', 'Lists rent/sale properties, manages tenants and rent collection.', true, false),
  ('pg_operator', 'PG / Co-living Operator', 'Manages PG buildings, floors, rooms, beds, rules, KYC, and billing.', true, false),
  ('hotel_host', 'Hotel / Resort / Stay Host', 'Manages short-stay/hotel rooms, rate calendars, and bookings.', true, false),
  ('tenant', 'Tenant', 'Searches PG/rentals, submits KYC, signs agreements, pays rent, raises tickets.', true, false),
  ('guest', 'Guest / Stayer', 'Searches short stays/hotels, books, pays, reviews, raises issues.', true, false),
  ('buyer', 'Buyer / Seeker', 'Searches sale and land listings and submits enquiries.', true, false)
on conflict (slug) do nothing;

-- ============================================================================
-- 2. PERMISSIONS
-- ============================================================================
insert into public.permissions (key, module, description)
values
  ('admin:roles:manage', 'admin', 'Create/edit roles and permission mappings'),
  ('admin:staff:manage', 'admin', 'Create/deactivate staff accounts and assign staff roles'),
  ('admin:settings:manage', 'admin', 'Configure global platform settings and feature flags'),
  ('admin:audit:read', 'admin', 'View immutable audit logs'),
  ('users:account:read_any', 'users', 'View user profiles for support, verification, or moderation'),
  ('users:account:suspend', 'users', 'Warn or suspend user accounts'),
  ('users:kyc:read_any', 'users', 'View tenant KYC records (audited)'),
  ('users:kyc:verify', 'users', 'Approve or reject tenant KYC documents'),
  ('listings:public:search', 'listings', 'Search public verified listings'),
  ('listings:own:create', 'listings', 'Create property listings'),
  ('listings:own:update', 'listings', 'Edit owned or assigned property listings'),
  ('listings:any:verify', 'listings', 'Approve or reject listing verification badges'),
  ('listings:any:hide', 'listings', 'Hide or delist flagged properties'),
  ('sales:enquiry:create', 'listings', 'Submit sale or rental visit enquiries'),
  ('sales:lead:manage_own', 'listings', 'Manage incoming leads for own properties'),
  ('pg:property:manage_own', 'pg', 'Create/edit PG properties and staff memberships'),
  ('pg:inventory:manage_own', 'pg', 'Manage floors, rooms, and beds for assigned properties'),
  ('pg:rules:manage_own', 'pg', 'Configure house rules for assigned properties'),
  ('pg:tenant:onboard_own', 'pg', 'Allot beds and onboard tenants for assigned properties'),
  ('pg:agreement:manage_own', 'pg', 'Generate/manage rental agreements for assigned properties'),
  ('billing:invoice:create_own', 'billing', 'Generate rent/deposit/utility invoices'),
  ('billing:invoice:read', 'billing', 'View invoices within authorized scope'),
  ('billing:payment:pay', 'billing', 'Pay rent/booking invoices online'),
  ('billing:payment:record_offline', 'billing', 'Record verified offline cash/UPI payments'),
  ('billing:refund:approve', 'billing', 'Approve deposit settlements or refunds'),
  ('billing:payout:manage', 'billing', 'Release and reconcile host/owner payouts'),
  ('billing:reports:read', 'billing', 'View financial ledgers and revenue reports'),
  ('tickets:tenant_owner:create', 'tickets', 'Create tenant-to-owner maintenance/PG tickets'),
  ('tickets:tenant_owner:respond', 'tickets', 'Respond to and resolve tenant-to-owner tickets'),
  ('tickets:support:create', 'tickets', 'Create platform support tickets'),
  ('tickets:support:manage_any', 'tickets', 'Triage, assign, and resolve support/escalated tickets'),
  ('complaints:create', 'tickets', 'File trust & safety complaints'),
  ('complaints:moderate_any', 'tickets', 'Investigate complaints and issue moderation actions'),
  ('stays:calendar:manage_own', 'stays', 'Manage availability calendar and nightly rates'),
  ('stays:booking:create', 'stays', 'Book short stays or hotel rooms'),
  ('stays:booking:manage_own', 'stays', 'Manage/cancel bookings within scope'),
  ('hotels:housekeeping:manage_own', 'stays', 'Manage hotel housekeeping and front-desk state')
on conflict (key) do nothing;

-- ============================================================================
-- 3. ROLE -> PERMISSION MAPPINGS
-- ============================================================================
with mappings (role_slug, perm_key, scope) as (
  values
    -- Super Admin gets everything at global scope (expanded below too)
    ('super_admin', 'admin:roles:manage', 'global'),
    ('super_admin', 'admin:staff:manage', 'global'),
    ('super_admin', 'admin:settings:manage', 'global'),
    ('super_admin', 'admin:audit:read', 'global'),

    -- Support Agent
    ('staff_support_agent', 'users:account:read_any', 'global'),
    ('staff_support_agent', 'listings:public:search', 'global'),
    ('staff_support_agent', 'billing:invoice:read', 'global'),
    ('staff_support_agent', 'tickets:tenant_owner:respond', 'global'),
    ('staff_support_agent', 'tickets:support:create', 'global'),
    ('staff_support_agent', 'tickets:support:manage_any', 'global'),
    ('staff_support_agent', 'stays:booking:manage_own', 'global'),

    -- Listing Verifier
    ('staff_listing_verifier', 'users:account:read_any', 'global'),
    ('staff_listing_verifier', 'users:kyc:read_any', 'global'),
    ('staff_listing_verifier', 'users:kyc:verify', 'global'),
    ('staff_listing_verifier', 'listings:public:search', 'global'),
    ('staff_listing_verifier', 'listings:any:verify', 'global'),
    ('staff_listing_verifier', 'listings:any:hide', 'global'),
    ('staff_listing_verifier', 'tickets:support:create', 'global'),

    -- Sales / Onboarding
    ('staff_sales_onboarding', 'users:account:read_any', 'global'),
    ('staff_sales_onboarding', 'listings:public:search', 'global'),
    ('staff_sales_onboarding', 'listings:own:create', 'global'),
    ('staff_sales_onboarding', 'listings:own:update', 'global'),
    ('staff_sales_onboarding', 'sales:lead:manage_own', 'global'),
    ('staff_sales_onboarding', 'pg:property:manage_own', 'global'),
    ('staff_sales_onboarding', 'pg:inventory:manage_own', 'global'),
    ('staff_sales_onboarding', 'tickets:support:create', 'global'),

    -- Finance
    ('staff_finance', 'admin:audit:read', 'global'),
    ('staff_finance', 'users:account:read_any', 'global'),
    ('staff_finance', 'billing:invoice:create_own', 'global'),
    ('staff_finance', 'billing:invoice:read', 'global'),
    ('staff_finance', 'billing:payment:record_offline', 'global'),
    ('staff_finance', 'billing:refund:approve', 'global'),
    ('staff_finance', 'billing:payout:manage', 'global'),
    ('staff_finance', 'billing:reports:read', 'global'),
    ('staff_finance', 'tickets:support:create', 'global'),
    ('staff_finance', 'tickets:support:manage_any', 'global'),

    -- Complaints Manager
    ('staff_complaints_manager', 'admin:audit:read', 'global'),
    ('staff_complaints_manager', 'users:account:read_any', 'global'),
    ('staff_complaints_manager', 'users:account:suspend', 'global'),
    ('staff_complaints_manager', 'users:kyc:read_any', 'global'),
    ('staff_complaints_manager', 'listings:any:hide', 'global'),
    ('staff_complaints_manager', 'tickets:tenant_owner:respond', 'global'),
    ('staff_complaints_manager', 'tickets:support:create', 'global'),
    ('staff_complaints_manager', 'tickets:support:manage_any', 'global'),
    ('staff_complaints_manager', 'complaints:moderate_any', 'global'),

    -- Property Owner
    ('property_owner', 'listings:public:search', 'global'),
    ('property_owner', 'listings:own:create', 'property'),
    ('property_owner', 'listings:own:update', 'property'),
    ('property_owner', 'sales:lead:manage_own', 'property'),
    ('property_owner', 'pg:property:manage_own', 'property'),
    ('property_owner', 'pg:inventory:manage_own', 'property'),
    ('property_owner', 'pg:rules:manage_own', 'property'),
    ('property_owner', 'pg:tenant:onboard_own', 'property'),
    ('property_owner', 'pg:agreement:manage_own', 'property'),
    ('property_owner', 'users:kyc:read_any', 'property'),
    ('property_owner', 'users:kyc:verify', 'property'),
    ('property_owner', 'billing:invoice:create_own', 'property'),
    ('property_owner', 'billing:invoice:read', 'property'),
    ('property_owner', 'billing:payment:record_offline', 'property'),
    ('property_owner', 'billing:refund:approve', 'property'),
    ('property_owner', 'billing:payout:manage', 'own'),
    ('property_owner', 'billing:reports:read', 'property'),
    ('property_owner', 'tickets:tenant_owner:respond', 'property'),
    ('property_owner', 'tickets:support:create', 'own'),
    ('property_owner', 'complaints:create', 'own'),

    -- PG / Co-living Operator
    ('pg_operator', 'listings:public:search', 'global'),
    ('pg_operator', 'listings:own:create', 'property'),
    ('pg_operator', 'listings:own:update', 'property'),
    ('pg_operator', 'sales:lead:manage_own', 'property'),
    ('pg_operator', 'pg:property:manage_own', 'property'),
    ('pg_operator', 'pg:inventory:manage_own', 'property'),
    ('pg_operator', 'pg:rules:manage_own', 'property'),
    ('pg_operator', 'pg:tenant:onboard_own', 'property'),
    ('pg_operator', 'pg:agreement:manage_own', 'property'),
    ('pg_operator', 'users:kyc:read_any', 'property'),
    ('pg_operator', 'users:kyc:verify', 'property'),
    ('pg_operator', 'billing:invoice:create_own', 'property'),
    ('pg_operator', 'billing:invoice:read', 'property'),
    ('pg_operator', 'billing:payment:record_offline', 'property'),
    ('pg_operator', 'billing:refund:approve', 'property'),
    ('pg_operator', 'billing:payout:manage', 'own'),
    ('pg_operator', 'billing:reports:read', 'property'),
    ('pg_operator', 'tickets:tenant_owner:respond', 'property'),
    ('pg_operator', 'tickets:support:create', 'own'),
    ('pg_operator', 'complaints:create', 'own'),

    -- Hotel / Resort / Stay Host
    ('hotel_host', 'listings:public:search', 'global'),
    ('hotel_host', 'listings:own:create', 'property'),
    ('hotel_host', 'listings:own:update', 'property'),
    ('hotel_host', 'billing:invoice:read', 'property'),
    ('hotel_host', 'billing:payout:manage', 'own'),
    ('hotel_host', 'billing:reports:read', 'property'),
    ('hotel_host', 'tickets:support:create', 'own'),
    ('hotel_host', 'complaints:create', 'own'),
    ('hotel_host', 'stays:calendar:manage_own', 'property'),
    ('hotel_host', 'stays:booking:manage_own', 'property'),
    ('hotel_host', 'hotels:housekeeping:manage_own', 'property'),

    -- Tenant
    ('tenant', 'listings:public:search', 'global'),
    ('tenant', 'sales:enquiry:create', 'own'),
    ('tenant', 'users:kyc:read_any', 'own'),
    ('tenant', 'pg:agreement:manage_own', 'own'),
    ('tenant', 'billing:invoice:read', 'own'),
    ('tenant', 'billing:payment:pay', 'own'),
    ('tenant', 'tickets:tenant_owner:create', 'own'),
    ('tenant', 'tickets:tenant_owner:respond', 'own'),
    ('tenant', 'tickets:support:create', 'own'),
    ('tenant', 'complaints:create', 'own'),

    -- Guest / Stayer
    ('guest', 'listings:public:search', 'global'),
    ('guest', 'billing:invoice:read', 'own'),
    ('guest', 'billing:payment:pay', 'own'),
    ('guest', 'tickets:support:create', 'own'),
    ('guest', 'complaints:create', 'own'),
    ('guest', 'stays:booking:create', 'own'),
    ('guest', 'stays:booking:manage_own', 'own'),

    -- Buyer / Seeker
    ('buyer', 'listings:public:search', 'global'),
    ('buyer', 'sales:enquiry:create', 'own'),
    ('buyer', 'tickets:support:create', 'own'),
    ('buyer', 'complaints:create', 'own')
)
insert into public.role_permissions (role_id, permission_id, scope)
select r.id, p.id, m.scope
from mappings m
join public.roles r on r.slug = m.role_slug
join public.permissions p on p.key = m.perm_key
on conflict (role_id, permission_id) do update set scope = excluded.scope;

-- Ensure super_admin holds every permission at global scope
insert into public.role_permissions (role_id, permission_id, scope)
select r.id, p.id, 'global'
from public.roles r
cross join public.permissions p
where r.slug = 'super_admin'
on conflict (role_id, permission_id) do update set scope = 'global';

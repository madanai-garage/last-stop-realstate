-- 0002_pg_coliving_domain.sql
-- PG / Co-living inventory hierarchy, house rules, tenant onboarding, KYC, agreements, and billing.

-- ============================================================================
-- 1. ENUMS
-- ============================================================================
do $$ begin
  create type public.property_type as enum ('pg', 'coliving', 'rental_apartment', 'independent_house', 'hotel', 'resort', 'homestay');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.gender_policy as enum ('male', 'female', 'coed', 'family_only');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.listing_verification_status as enum ('draft', 'pending_review', 'verified', 'rejected', 'hidden');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.room_sharing_type as enum ('single', 'double', 'triple', 'four_plus', 'studio', '1bhk', '2bhk', '3bhk_plus');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.occupancy_status as enum ('vacant', 'reserved', 'occupied', 'maintenance', 'inactive');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.tenancy_status as enum ('onboarding', 'active', 'notice_given', 'moved_out', 'terminated', 'cancelled');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.kyc_doc_type as enum ('aadhaar_masked', 'pan', 'passport', 'driving_license', 'college_id', 'employment_letter', 'selfie');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.kyc_status as enum ('pending', 'verified', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.invoice_status as enum ('draft', 'issued', 'partially_paid', 'paid', 'overdue', 'void', 'refunded');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.payment_mode as enum ('upi', 'card', 'netbanking', 'wallet', 'cash', 'bank_transfer');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.payment_status as enum ('pending', 'captured', 'failed', 'refunded');
exception when duplicate_object then null; end $$;

-- ============================================================================
-- 2. PROPERTIES, MEMBERSHIPS & HOUSE RULES ("MyRules")
-- ============================================================================
create table if not exists public.properties (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id),
  name text not null,
  slug text unique,
  property_type public.property_type not null default 'pg',
  gender_policy public.gender_policy not null default 'coed',
  description text,
  ai_generated_description text,
  address_line1 text not null,
  address_line2 text,
  locality text not null,                    -- e.g. 'Marathahalli', 'HSR Layout'
  city text not null,                        -- e.g. 'Bengaluru'
  state text not null,
  pincode text not null,
  latitude numeric(9,6),
  longitude numeric(9,6),
  photos jsonb not null default '[]'::jsonb, -- [{url, caption, sort_order, is_cover}]
  amenities jsonb not null default '[]'::jsonb,
  verification_status public.listing_verification_status not null default 'draft',
  verified_by uuid references public.profiles(id),
  verified_at timestamptz,
  rejection_reason text,
  is_listed_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_properties_search
  on public.properties(city, locality, property_type, gender_policy)
  where is_listed_public = true and verification_status in ('verified', 'pending_review');

create index if not exists idx_properties_owner on public.properties(owner_id);

create table if not exists public.property_memberships (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  member_role public.property_member_role not null,
  is_active boolean not null default true,
  invited_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  unique (property_id, user_id)
);

create index if not exists idx_property_memberships_user on public.property_memberships(user_id) where is_active = true;

create table if not exists public.property_rules (
  property_id uuid primary key references public.properties(id) on delete cascade,
  gate_closing_time time,                    -- NULL = 24/7 no curfew
  visitors_allowed boolean not null default true,
  visitor_hours text,                        -- e.g. '09:00-21:00'
  overnight_guests_allowed boolean not null default false,
  smoking_allowed boolean not null default false,
  alcohol_allowed boolean not null default false,
  pets_allowed boolean not null default false,
  non_veg_allowed boolean not null default true,
  notice_period_days integer not null default 30 check (notice_period_days >= 0),
  lock_in_months integer not null default 0 check (lock_in_months >= 0),
  food_included boolean not null default false,
  meal_timings jsonb not null default '{}'::jsonb,
  quiet_hours text,
  custom_rules jsonb not null default '[]'::jsonb, -- [{title, description, penalty_note}]
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- 3. FLOORS, ROOMS & BEDS
-- ============================================================================
create table if not exists public.floors (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  floor_number integer not null,
  label text not null,                       -- e.g. 'Ground Floor', '2nd Floor'
  created_at timestamptz not null default now(),
  unique (property_id, floor_number)
);

create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  floor_id uuid not null references public.floors(id) on delete cascade,
  room_number text not null,
  sharing_type public.room_sharing_type not null,
  capacity integer not null check (capacity > 0),
  base_rent_paise bigint not null check (base_rent_paise >= 0),
  default_deposit_paise bigint not null default 0 check (default_deposit_paise >= 0),
  has_ac boolean not null default false,
  has_attached_bath boolean not null default true,
  has_balcony boolean not null default false,
  amenities jsonb not null default '[]'::jsonb,
  status public.occupancy_status not null default 'vacant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (property_id, room_number)
);

create index if not exists idx_rooms_property on public.rooms(property_id, floor_id);

create table if not exists public.beds (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  room_id uuid not null references public.rooms(id) on delete cascade,
  bed_code text not null,                    -- e.g. '101-A', '101-B'
  rent_override_paise bigint check (rent_override_paise >= 0),
  deposit_override_paise bigint check (deposit_override_paise >= 0),
  occupancy_status public.occupancy_status not null default 'vacant',
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (room_id, bed_code)
);

create index if not exists idx_beds_property_status on public.beds(property_id, occupancy_status);

-- ============================================================================
-- 4. TENANCIES, KYC & RENTAL AGREEMENTS
-- ============================================================================
create table if not exists public.tenancies (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete restrict,
  room_id uuid not null references public.rooms(id) on delete restrict,
  bed_id uuid references public.beds(id) on delete restrict, -- NULL if full room/flat rented
  tenant_id uuid not null references public.profiles(id) on delete restrict,
  move_in_date date not null,
  expected_move_out_date date,
  notice_given_at timestamptz,
  actual_move_out_date date,
  monthly_rent_paise bigint not null check (monthly_rent_paise >= 0),
  security_deposit_paise bigint not null default 0 check (security_deposit_paise >= 0),
  billing_day_of_month integer not null default 1 check (billing_day_of_month between 1 and 28),
  notice_period_days integer not null default 30 check (notice_period_days >= 0),
  lock_in_months integer not null default 0 check (lock_in_months >= 0),
  status public.tenancy_status not null default 'onboarding',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Critical invariant: a single bed cannot have two active/onboarding/notice tenancies simultaneously
create unique index if not exists uq_active_tenancy_per_bed
  on public.tenancies(bed_id)
  where bed_id is not null and status in ('onboarding', 'active', 'notice_given');

create index if not exists idx_tenancies_tenant on public.tenancies(tenant_id, status);
create index if not exists idx_tenancies_property on public.tenancies(property_id, status);

create table if not exists public.tenant_kyc (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.profiles(id) on delete cascade,
  tenancy_id uuid references public.tenancies(id) on delete set null,
  doc_type public.kyc_doc_type not null,
  masked_doc_number text,                    -- Always masked (e.g. XXXX-XXXX-1234)
  storage_path text not null,                -- Private encrypted bucket path only
  verification_status public.kyc_status not null default 'pending',
  provider text,                             -- e.g. 'digilocker', 'manual_review'
  provider_ref text,
  verified_by uuid references public.profiles(id),
  verified_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_tenant_kyc_tenant on public.tenant_kyc(tenant_id);

create table if not exists public.rental_agreements (
  id uuid primary key default gen_random_uuid(),
  tenancy_id uuid not null unique references public.tenancies(id) on delete cascade,
  template_version text not null default 'v1',
  rules_snapshot jsonb not null,             -- Frozen copy of property_rules at signing
  terms_text text,
  esign_provider text,                       -- e.g. 'digio', 'leegality', 'in_app_otp'
  esign_request_id text,
  esign_status text not null default 'pending' check (esign_status in ('pending', 'sent', 'signed', 'declined', 'expired')),
  signed_pdf_path text,
  signed_by_tenant_at timestamptz,
  signed_by_owner_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- 5. INVOICES, LINE ITEMS, PAYMENTS & REMINDERS
-- ============================================================================
create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  invoice_number text not null unique,
  property_id uuid not null references public.properties(id) on delete restrict,
  tenancy_id uuid not null references public.tenancies(id) on delete restrict,
  tenant_id uuid not null references public.profiles(id) on delete restrict,
  billing_period_start date not null,
  billing_period_end date not null,
  due_date date not null,
  subtotal_paise bigint not null check (subtotal_paise >= 0),
  tax_paise bigint not null default 0 check (tax_paise >= 0),
  discount_paise bigint not null default 0 check (discount_paise >= 0),
  total_paise bigint not null check (total_paise >= 0),
  paid_paise bigint not null default 0 check (paid_paise >= 0),
  status public.invoice_status not null default 'issued',
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_invoices_tenant_status on public.invoices(tenant_id, status);
create index if not exists idx_invoices_property_due on public.invoices(property_id, due_date, status);

create table if not exists public.invoice_line_items (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete cascade,
  item_type text not null check (item_type in ('rent', 'deposit', 'electricity', 'water', 'food', 'wifi', 'maintenance', 'late_fee', 'discount', 'deposit_deduction', 'other')),
  description text not null,
  quantity numeric(10,2) not null default 1,
  unit_amount_paise bigint not null,
  amount_paise bigint not null,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete restrict,
  property_id uuid not null references public.properties(id) on delete restrict,
  tenant_id uuid not null references public.profiles(id) on delete restrict,
  amount_paise bigint not null check (amount_paise > 0),
  mode public.payment_mode not null,
  status public.payment_status not null default 'pending',
  gateway_name text,                         -- 'razorpay' | 'cashfree' | 'offline'
  gateway_order_id text,
  gateway_payment_id text unique,            -- Guarantees webhook idempotency
  idempotency_key text unique,
  gateway_payload jsonb,
  recorded_by uuid references public.profiles(id),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_payments_invoice on public.payments(invoice_id);

create table if not exists public.payment_reminders (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete cascade,
  tenant_id uuid not null references public.profiles(id) on delete cascade,
  channel text not null check (channel in ('whatsapp', 'sms', 'email', 'push')),
  reminder_stage text not null check (reminder_stage in ('before_due', 'on_due', 'overdue_1', 'overdue_2', 'final_notice')),
  scheduled_for timestamptz not null,
  sent_at timestamptz,
  delivery_status text not null default 'scheduled' check (delivery_status in ('scheduled', 'sent', 'delivered', 'failed', 'cancelled')),
  provider_message_id text,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- 6. UPDATED_AT TRIGGERS & PROPERTY ACCESS HELPER
-- ============================================================================
create trigger trg_properties_updated_at before update on public.properties for each row execute function public.set_updated_at();
create trigger trg_property_rules_updated_at before update on public.property_rules for each row execute function public.set_updated_at();
create trigger trg_rooms_updated_at before update on public.rooms for each row execute function public.set_updated_at();
create trigger trg_beds_updated_at before update on public.beds for each row execute function public.set_updated_at();
create trigger trg_tenancies_updated_at before update on public.tenancies for each row execute function public.set_updated_at();
create trigger trg_tenant_kyc_updated_at before update on public.tenant_kyc for each row execute function public.set_updated_at();
create trigger trg_rental_agreements_updated_at before update on public.rental_agreements for each row execute function public.set_updated_at();
create trigger trg_invoices_updated_at before update on public.invoices for each row execute function public.set_updated_at();
create trigger trg_payments_updated_at before update on public.payments for each row execute function public.set_updated_at();

create or replace function public.is_property_member(p_user_id uuid, p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.properties p
    where p.id = p_property_id and p.owner_id = p_user_id
  )
  or exists (
    select 1 from public.property_memberships pm
    where pm.property_id = p_property_id
      and pm.user_id = p_user_id
      and pm.is_active = true
  );
$$;

-- ============================================================================
-- 7. ROW LEVEL SECURITY (RLS) - TENANT ISOLATION
-- ============================================================================
alter table public.properties enable row level security;
alter table public.property_memberships enable row level security;
alter table public.property_rules enable row level security;
alter table public.floors enable row level security;
alter table public.rooms enable row level security;
alter table public.beds enable row level security;
alter table public.tenancies enable row level security;
alter table public.tenant_kyc enable row level security;
alter table public.rental_agreements enable row level security;
alter table public.invoices enable row level security;
alter table public.invoice_line_items enable row level security;
alter table public.payments enable row level security;
alter table public.payment_reminders enable row level security;

-- Properties: public read when listed & not hidden; members & authorized staff read/manage
create policy "properties_public_read" on public.properties
  for select using (
    (is_listed_public = true and verification_status in ('verified', 'pending_review'))
    or public.is_property_member(auth.uid(), properties.id)
    or public.user_has_permission(auth.uid(), 'listings:any:verify', 'global')
    or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "properties_owner_write" on public.properties
  for all using (
    owner_id = auth.uid()
    or public.is_property_member(auth.uid(), properties.id)
    or public.is_super_admin(auth.uid())
  );

create policy "property_memberships_read" on public.property_memberships
  for select using (
    user_id = auth.uid()
    or public.is_property_member(auth.uid(), property_id)
    or public.user_has_permission(auth.uid(), 'users:account:read_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "property_memberships_manage" on public.property_memberships
  for all using (
    exists (
      select 1 from public.properties p
      where p.id = property_id and p.owner_id = auth.uid()
    )
    or public.is_super_admin(auth.uid())
  );

-- Property rules, floors, rooms, beds follow property visibility / membership
create policy "property_rules_read" on public.property_rules
  for select using (
    exists (
      select 1 from public.properties p
      where p.id = property_id
        and ((p.is_listed_public = true and p.verification_status <> 'hidden')
          or public.is_property_member(auth.uid(), p.id)
          or public.is_super_admin(auth.uid()))
    )
  );

create policy "property_rules_manage" on public.property_rules
  for all using (public.is_property_member(auth.uid(), property_id) or public.is_super_admin(auth.uid()));

create policy "floors_manage" on public.floors
  for all using (public.is_property_member(auth.uid(), property_id) or public.is_super_admin(auth.uid()));

create policy "rooms_read" on public.rooms
  for select using (
    exists (
      select 1 from public.properties p
      where p.id = property_id
        and ((p.is_listed_public = true and p.verification_status <> 'hidden')
          or public.is_property_member(auth.uid(), p.id)
          or public.is_super_admin(auth.uid()))
    )
  );

create policy "rooms_manage" on public.rooms
  for all using (public.is_property_member(auth.uid(), property_id) or public.is_super_admin(auth.uid()));

create policy "beds_read_member_or_tenant" on public.beds
  for select using (
    public.is_property_member(auth.uid(), property_id)
    or exists (select 1 from public.tenancies t where t.bed_id = beds.id and t.tenant_id = auth.uid())
    or public.is_super_admin(auth.uid())
  );

create policy "beds_manage" on public.beds
  for all using (public.is_property_member(auth.uid(), property_id) or public.is_super_admin(auth.uid()));

-- Tenancies: strictly isolated to the tenant themselves, the property's members, or admin/support
create policy "tenancies_read_isolated" on public.tenancies
  for select using (
    tenant_id = auth.uid()
    or public.is_property_member(auth.uid(), property_id)
    or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "tenancies_manage_property" on public.tenancies
  for all using (public.is_property_member(auth.uid(), property_id) or public.is_super_admin(auth.uid()));

-- Tenant KYC: HIGHEST SENSITIVITY. Strictly self, property member (for active/onboarding tenancy), or authorized KYC verifier
create policy "tenant_kyc_read_strict" on public.tenant_kyc
  for select using (
    tenant_id = auth.uid()
    or exists (
      select 1 from public.tenancies t
      where t.id = tenancy_id and public.is_property_member(auth.uid(), t.property_id)
    )
    or public.user_has_permission(auth.uid(), 'users:kyc:read_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "tenant_kyc_insert_self" on public.tenant_kyc
  for insert with check (tenant_id = auth.uid() or public.is_super_admin(auth.uid()));

create policy "tenant_kyc_verify_authorized" on public.tenant_kyc
  for update using (
    public.user_has_permission(auth.uid(), 'users:kyc:verify', 'global')
    or exists (
      select 1 from public.tenancies t
      where t.id = tenancy_id and public.is_property_member(auth.uid(), t.property_id)
    )
    or public.is_super_admin(auth.uid())
  );

-- Agreements, Invoices, Line Items, Payments: strict tenant/property isolation
create policy "agreements_read_strict" on public.rental_agreements
  for select using (
    exists (
      select 1 from public.tenancies t
      where t.id = tenancy_id
        and (t.tenant_id = auth.uid() or public.is_property_member(auth.uid(), t.property_id))
    )
    or public.is_super_admin(auth.uid())
  );

create policy "agreements_manage_property" on public.rental_agreements
  for all using (
    exists (
      select 1 from public.tenancies t
      where t.id = tenancy_id and public.is_property_member(auth.uid(), t.property_id)
    )
    or public.is_super_admin(auth.uid())
  );

create policy "invoices_read_strict" on public.invoices
  for select using (
    tenant_id = auth.uid()
    or public.is_property_member(auth.uid(), property_id)
    or public.user_has_permission(auth.uid(), 'billing:invoice:read', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "invoices_manage_property" on public.invoices
  for all using (
    public.is_property_member(auth.uid(), property_id)
    or public.user_has_permission(auth.uid(), 'billing:invoice:create_own', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "invoice_items_read_strict" on public.invoice_line_items
  for select using (
    exists (
      select 1 from public.invoices i
      where i.id = invoice_id
        and (i.tenant_id = auth.uid()
          or public.is_property_member(auth.uid(), i.property_id)
          or public.user_has_permission(auth.uid(), 'billing:invoice:read', 'global'))
    )
  );

create policy "invoice_items_manage_property" on public.invoice_line_items
  for all using (
    exists (
      select 1 from public.invoices i
      where i.id = invoice_id
        and (public.is_property_member(auth.uid(), i.property_id)
          or public.user_has_permission(auth.uid(), 'billing:invoice:create_own', 'global'))
    )
    or public.is_super_admin(auth.uid())
  );

create policy "payments_read_strict" on public.payments
  for select using (
    tenant_id = auth.uid()
    or public.is_property_member(auth.uid(), property_id)
    or public.user_has_permission(auth.uid(), 'billing:reports:read', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "payments_record_offline_or_admin" on public.payments
  for insert with check (
    (
      gateway_name = 'offline'
      and (
        public.is_property_member(auth.uid(), property_id)
        or public.user_has_permission(auth.uid(), 'billing:payment:record_offline', 'global')
      )
    )
    or public.is_super_admin(auth.uid())
  );

create policy "reminders_read_strict" on public.payment_reminders
  for select using (
    tenant_id = auth.uid()
    or exists (
      select 1 from public.invoices i
      where i.id = invoice_id and public.is_property_member(auth.uid(), i.property_id)
    )
    or public.is_super_admin(auth.uid())
  );

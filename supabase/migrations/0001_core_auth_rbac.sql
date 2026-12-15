-- 0001_core_auth_rbac.sql
-- Core identity, dynamic RBAC (roles -> permissions), property memberships, and immutable audit logs.
-- Designed for Supabase / PostgreSQL 15+.

create extension if not exists "pgcrypto";

-- ============================================================================
-- 1. ENUMS
-- ============================================================================
do $$ begin
  create type public.account_status as enum ('active', 'warned', 'suspended', 'deleted');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.property_member_role as enum ('owner', 'operator', 'warden', 'caretaker', 'accountant');
exception when duplicate_object then null; end $$;

-- ============================================================================
-- 2. PROFILES (1:1 with auth.users)
-- ============================================================================
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text unique,
  email text unique,
  avatar_url text,
  status public.account_status not null default 'active',
  suspended_reason text,
  suspended_until timestamptz,
  preferred_language text not null default 'en',
  whatsapp_opt_in boolean not null default true,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_phone on public.profiles(phone);
create index if not exists idx_profiles_status on public.profiles(status);

-- ============================================================================
-- 3. DYNAMIC ROLES & PERMISSIONS
-- ============================================================================
create table if not exists public.roles (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,                 -- e.g. 'super_admin', 'staff_support_agent', 'pg_operator'
  name text not null,
  description text,
  is_system boolean not null default false,  -- true for built-in roles that cannot be deleted
  is_staff_role boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.permissions (
  id uuid primary key default gen_random_uuid(),
  key text not null unique,                  -- e.g. 'tickets:support:manage_any'
  module text not null,                      -- e.g. 'admin', 'listings', 'pg', 'billing', 'tickets'
  description text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.role_permissions (
  role_id uuid not null references public.roles(id) on delete cascade,
  permission_id uuid not null references public.permissions(id) on delete cascade,
  scope text not null default 'own' check (scope in ('global', 'property', 'own')),
  created_at timestamptz not null default now(),
  primary key (role_id, permission_id)
);

create table if not exists public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  role_id uuid not null references public.roles(id) on delete cascade,
  assigned_by uuid references public.profiles(id),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (user_id, role_id)
);

create index if not exists idx_user_roles_user on public.user_roles(user_id) where is_active = true;

-- ============================================================================
-- 4. IMMUTABLE AUDIT LOGS
-- ============================================================================
create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  action text not null,                      -- e.g. 'role.assigned', 'kyc.viewed', 'user.suspended'
  entity_type text not null,                 -- e.g. 'profile', 'property', 'ticket', 'invoice'
  entity_id uuid,
  before_data jsonb,
  after_data jsonb,
  ip_address inet,
  user_agent text,
  created_at timestamptz not null default now()
);

create index if not exists idx_audit_logs_actor on public.audit_logs(actor_id, created_at desc);
create index if not exists idx_audit_logs_entity on public.audit_logs(entity_type, entity_id, created_at desc);

-- ============================================================================
-- 5. HELPER FUNCTIONS FOR RLS & API AUTHORIZATION
-- ============================================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger trg_roles_updated_at
  before update on public.roles
  for each row execute function public.set_updated_at();

-- Checks whether a user holds an active role with a given permission key (and optional minimum scope)
create or replace function public.user_has_permission(
  p_user_id uuid,
  p_permission_key text,
  p_required_scope text default null
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles ur
    join public.roles r on r.id = ur.role_id and r.is_active = true
    join public.role_permissions rp on rp.role_id = r.id
    join public.permissions p on p.id = rp.permission_id
    join public.profiles prof on prof.id = ur.user_id and prof.status in ('active', 'warned')
    where ur.user_id = p_user_id
      and ur.is_active = true
      and p.key = p_permission_key
      and (
        p_required_scope is null
        or rp.scope = 'global'
        or rp.scope = p_required_scope
      )
  );
$$;

create or replace function public.is_super_admin(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles ur
    join public.roles r on r.id = ur.role_id
    where ur.user_id = p_user_id
      and ur.is_active = true
      and r.is_active = true
      and r.slug = 'super_admin'
  );
$$;

-- ============================================================================
-- 6. ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.roles enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.user_roles enable row level security;
alter table public.audit_logs enable row level security;

-- Profiles: users read/update own profile; staff with users:account:read_any can read any
create policy "profiles_select_self_or_staff" on public.profiles
  for select using (
    auth.uid() = id
    or public.user_has_permission(auth.uid(), 'users:account:read_any', 'global')
  );

create policy "profiles_update_self" on public.profiles
  for update using (auth.uid() = id)
  with check (auth.uid() = id);

create policy "profiles_admin_all" on public.profiles
  for all using (public.is_super_admin(auth.uid()));

-- Roles / Permissions: readable by authenticated users (to render UI), writable only by super_admin
create policy "roles_select_authenticated" on public.roles
  for select using (auth.role() = 'authenticated');

create policy "roles_manage_super_admin" on public.roles
  for all using (public.user_has_permission(auth.uid(), 'admin:roles:manage', 'global'));

create policy "permissions_select_authenticated" on public.permissions
  for select using (auth.role() = 'authenticated');

create policy "permissions_manage_super_admin" on public.permissions
  for all using (public.user_has_permission(auth.uid(), 'admin:roles:manage', 'global'));

create policy "role_permissions_select_authenticated" on public.role_permissions
  for select using (auth.role() = 'authenticated');

create policy "role_permissions_manage_super_admin" on public.role_permissions
  for all using (public.user_has_permission(auth.uid(), 'admin:roles:manage', 'global'));

-- User roles: user can see their own roles; super_admin (or staff manager) manages assignments
create policy "user_roles_select_self_or_admin" on public.user_roles
  for select using (
    user_id = auth.uid()
    or public.user_has_permission(auth.uid(), 'admin:staff:manage', 'global')
    or public.user_has_permission(auth.uid(), 'users:account:read_any', 'global')
  );

create policy "user_roles_manage_admin" on public.user_roles
  for all using (public.user_has_permission(auth.uid(), 'admin:staff:manage', 'global'));

-- Audit logs: append-only via service/security-definer functions; readable only by authorized admin/auditors
create policy "audit_logs_select_authorized" on public.audit_logs
  for select using (public.user_has_permission(auth.uid(), 'admin:audit:read', 'global'));

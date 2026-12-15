-- 0003_ticketing_complaints.sql
-- Unified ticketing engine: Tenant->Owner, User->Platform Support, Trust & Safety Complaints,
-- SLA policies, auto-escalations, omnichannel metadata, AI triage fields, and moderation actions.

-- ============================================================================
-- 1. ENUMS
-- ============================================================================
do $$ begin
  create type public.ticket_type as enum ('tenant_to_owner', 'platform_support', 'complaint');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.ticket_priority as enum ('low', 'normal', 'high', 'urgent');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.ticket_status as enum (
    'open',
    'in_progress',
    'waiting_on_requester',
    'escalated',
    'resolved',
    'closed'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.ticket_channel as enum ('in_app', 'whatsapp', 'email', 'phone', 'ai_chatbot');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.moderation_action_type as enum (
    'warning',
    'hide_listing',
    'unhide_listing',
    'suspend_account',
    'unsuspend_account',
    'dismiss'
  );
exception when duplicate_object then null; end $$;

-- ============================================================================
-- 2. SLA POLICIES
-- ============================================================================
create table if not exists public.sla_policies (
  id uuid primary key default gen_random_uuid(),
  ticket_type public.ticket_type not null,
  priority public.ticket_priority not null,
  first_response_minutes integer not null check (first_response_minutes > 0),
  resolution_minutes integer not null check (resolution_minutes > 0),
  escalate_to_role_slug text not null default 'staff_support_agent',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (ticket_type, priority)
);

insert into public.sla_policies (ticket_type, priority, first_response_minutes, resolution_minutes, escalate_to_role_slug)
values
  ('tenant_to_owner', 'urgent', 120, 720, 'staff_support_agent'),
  ('tenant_to_owner', 'high', 360, 1440, 'staff_support_agent'),
  ('tenant_to_owner', 'normal', 720, 2880, 'staff_support_agent'),
  ('tenant_to_owner', 'low', 1440, 4320, 'staff_support_agent'),
  ('platform_support', 'urgent', 60, 480, 'super_admin'),
  ('platform_support', 'high', 240, 1440, 'super_admin'),
  ('platform_support', 'normal', 480, 2880, 'super_admin'),
  ('platform_support', 'low', 1440, 4320, 'super_admin'),
  ('complaint', 'urgent', 30, 360, 'super_admin'),
  ('complaint', 'high', 120, 1440, 'super_admin'),
  ('complaint', 'normal', 240, 2880, 'super_admin'),
  ('complaint', 'low', 720, 4320, 'super_admin')
on conflict (ticket_type, priority) do nothing;

-- ============================================================================
-- 3. TICKETS, COMMENTS & ATTACHMENTS
-- ============================================================================
create sequence if not exists public.ticket_number_seq start 1001;

create table if not exists public.tickets (
  id uuid primary key default gen_random_uuid(),
  ticket_number text not null unique default ('TKT-' || nextval('public.ticket_number_seq')::text),
  ticket_type public.ticket_type not null,
  category text not null,                    -- e.g. 'plumbing', 'payments', 'fake_listing'
  priority public.ticket_priority not null default 'normal',
  status public.ticket_status not null default 'open',
  source_channel public.ticket_channel not null default 'in_app',
  external_thread_id text,                   -- WhatsApp conversation ID / email Message-ID / call SID

  -- Actors & Domain Links
  requester_id uuid not null references public.profiles(id) on delete restrict,
  assigned_to uuid references public.profiles(id) on delete set null,
  property_id uuid references public.properties(id) on delete set null,
  tenancy_id uuid references public.tenancies(id) on delete set null,
  against_user_id uuid references public.profiles(id) on delete set null, -- For complaints

  -- Content
  subject text not null,
  description text not null,

  -- SLA & Escalation Tracking
  first_response_due_at timestamptz,
  resolution_due_at timestamptz,
  first_responded_at timestamptz,
  resolved_at timestamptz,
  closed_at timestamptz,
  escalation_level integer not null default 0,
  escalated_at timestamptz,

  -- AI Layer
  ai_category text,
  ai_priority_suggestion public.ticket_priority,
  ai_confidence numeric(4,3),
  ai_summary text,
  ai_suggested_reply text,
  ai_resolved_without_human boolean not null default false,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_tickets_status_sla
  on public.tickets(status, first_response_due_at, resolution_due_at)
  where status in ('open', 'in_progress', 'escalated');
create index if not exists idx_tickets_requester on public.tickets(requester_id, created_at desc);
create index if not exists idx_tickets_property on public.tickets(property_id, status);
create index if not exists idx_tickets_assigned on public.tickets(assigned_to, status);

create table if not exists public.ticket_comments (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete set null,
  author_type text not null default 'user' check (author_type in ('user', 'staff', 'owner', 'ai_bot', 'system')),
  source_channel public.ticket_channel not null default 'in_app',
  body text not null,
  is_internal boolean not null default false, -- Staff-only internal notes hidden from requester & property owner
  external_message_id text,
  created_at timestamptz not null default now()
);

create index if not exists idx_ticket_comments_ticket on public.ticket_comments(ticket_id, created_at asc);

create table if not exists public.ticket_attachments (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  comment_id uuid references public.ticket_comments(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id),
  storage_path text not null,
  mime_type text not null,
  file_size_bytes integer check (file_size_bytes > 0),
  created_at timestamptz not null default now()
);

-- ============================================================================
-- 4. ESCALATIONS & MODERATION ACTIONS
-- ============================================================================
create table if not exists public.ticket_escalations (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  from_level integer not null,
  to_level integer not null,
  reason text not null,                      -- 'first_response_sla_breach' | 'resolution_sla_breach' | 'manual'
  escalated_by uuid references public.profiles(id),
  escalated_to_role text not null,
  escalated_to_user uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.moderation_actions (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid references public.tickets(id) on delete set null,
  action_type public.moderation_action_type not null,
  target_user_id uuid references public.profiles(id) on delete set null,
  target_property_id uuid references public.properties(id) on delete set null,
  reason text not null,
  expires_at timestamptz,
  performed_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  check (target_user_id is not null or target_property_id is not null)
);

-- ============================================================================
-- 5. SLA AUTO-POPULATION TRIGGER & UPDATED_AT
-- ============================================================================
create or replace function public.apply_ticket_sla()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_first_min integer;
  v_res_min integer;
begin
  select first_response_minutes, resolution_minutes
    into v_first_min, v_res_min
  from public.sla_policies
  where ticket_type = new.ticket_type
    and priority = new.priority
    and is_active = true
  limit 1;

  if v_first_min is not null and new.first_response_due_at is null then
    new.first_response_due_at := now() + make_interval(mins => v_first_min);
  end if;

  if v_res_min is not null and new.resolution_due_at is null then
    new.resolution_due_at := now() + make_interval(mins => v_res_min);
  end if;

  return new;
end;
$$;

create trigger trg_tickets_apply_sla
  before insert on public.tickets
  for each row execute function public.apply_ticket_sla();

create trigger trg_tickets_updated_at
  before update on public.tickets
  for each row execute function public.set_updated_at();

-- ============================================================================
-- 6. ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.sla_policies enable row level security;
alter table public.tickets enable row level security;
alter table public.ticket_comments enable row level security;
alter table public.ticket_attachments enable row level security;
alter table public.ticket_escalations enable row level security;
alter table public.moderation_actions enable row level security;

create policy "sla_policies_read_auth" on public.sla_policies
  for select using (auth.role() = 'authenticated');

create policy "sla_policies_manage_admin" on public.sla_policies
  for all using (public.is_super_admin(auth.uid()));

-- Tickets: requester, assigned agent, property member (for tenant_to_owner only!), or authorized support/complaints staff
create policy "tickets_select_authorized" on public.tickets
  for select using (
    requester_id = auth.uid()
    or assigned_to = auth.uid()
    or (ticket_type = 'tenant_to_owner' and property_id is not null and public.is_property_member(auth.uid(), property_id))
    or (ticket_type in ('tenant_to_owner', 'platform_support') and public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global'))
    or (ticket_type = 'complaint' and public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global'))
    or public.is_super_admin(auth.uid())
  );

create policy "tickets_insert_authenticated" on public.tickets
  for insert with check (
    requester_id = auth.uid()
    or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "tickets_update_authorized" on public.tickets
  for update using (
    requester_id = auth.uid()
    or assigned_to = auth.uid()
    or (ticket_type = 'tenant_to_owner' and property_id is not null and public.is_property_member(auth.uid(), property_id))
    or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
  );

-- Comments: internal notes are strictly hidden from requesters and property owners
create policy "ticket_comments_select" on public.ticket_comments
  for select using (
    (
      is_internal = false
      and exists (
        select 1 from public.tickets t
        where t.id = ticket_id
          and (
            t.requester_id = auth.uid()
            or t.assigned_to = auth.uid()
            or (t.ticket_type = 'tenant_to_owner' and t.property_id is not null and public.is_property_member(auth.uid(), t.property_id))
          )
      )
    )
    or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "ticket_comments_insert" on public.ticket_comments
  for insert with check (
    (
      is_internal = false
      and author_id = auth.uid()
      and exists (
        select 1 from public.tickets t
        where t.id = ticket_id
          and (
            t.requester_id = auth.uid()
            or (t.ticket_type = 'tenant_to_owner' and t.property_id is not null and public.is_property_member(auth.uid(), t.property_id))
          )
      )
    )
    or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
  );

create policy "ticket_attachments_select" on public.ticket_attachments
  for select using (
    exists (
      select 1 from public.tickets t
      where t.id = ticket_id
        and (
          t.requester_id = auth.uid()
          or t.assigned_to = auth.uid()
          or (t.ticket_type = 'tenant_to_owner' and t.property_id is not null and public.is_property_member(auth.uid(), t.property_id))
          or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
          or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
          or public.is_super_admin(auth.uid())
        )
    )
  );

create policy "ticket_attachments_insert" on public.ticket_attachments
  for insert with check (
    uploaded_by = auth.uid()
    and exists (
      select 1 from public.tickets t
      where t.id = ticket_id
        and (
          t.requester_id = auth.uid()
          or t.assigned_to = auth.uid()
          or (t.ticket_type = 'tenant_to_owner' and t.property_id is not null and public.is_property_member(auth.uid(), t.property_id))
          or public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
          or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
          or public.is_super_admin(auth.uid())
        )
    )
  );

create policy "ticket_escalations_read_staff_or_member" on public.ticket_escalations
  for select using (
    public.user_has_permission(auth.uid(), 'tickets:support:manage_any', 'global')
    or public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
    or exists (
      select 1 from public.tickets t
      where t.id = ticket_id
        and (t.requester_id = auth.uid() or (t.property_id is not null and public.is_property_member(auth.uid(), t.property_id)))
    )
  );

create policy "moderation_actions_staff_only" on public.moderation_actions
  for all using (
    public.user_has_permission(auth.uid(), 'complaints:moderate_any', 'global')
    or public.is_super_admin(auth.uid())
  );

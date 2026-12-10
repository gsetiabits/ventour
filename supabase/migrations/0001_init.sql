-- Ventour initial schema
-- Money is always integer paise. Times are timestamptz (display in IST).

create extension if not exists postgis;
create extension if not exists pgcrypto;

-- ─────────────────────────────── Enums ───────────────────────────────
create type gender as enum ('male', 'female', 'other');
create type sport as enum ('badminton');
create type event_kind as enum ('tournament');
create type event_status as enum ('draft', 'published', 'postponed', 'cancelled', 'completed', 'unpublished');
create type open_to as enum ('local', 'city', 'state', 'national');
create type refund_preset as enum ('flexible', 'standard', 'strict');
create type category_event_type as enum ('mens_singles', 'womens_singles', 'mens_doubles', 'womens_doubles', 'mixed_doubles');
create type age_group as enum ('u11', 'u13', 'u15', 'u17', 'u19', 'open', 'o35', 'o45', 'o55');
create type skill_level as enum ('all', 'beginner', 'intermediate', 'advanced');
create type match_format as enum ('knockout', 'league');
create type registration_status as enum ('payment_pending', 'confirmed', 'waitlisted', 'expired', 'withdrawn', 'removed_by_host', 'cancelled');
create type removal_reason as enum ('breaks_category_rules', 'duplicate', 'other');
create type kyc_status as enum ('not_started', 'pending', 'verified', 'rejected');
create type payment_status as enum ('created', 'captured', 'failed', 'refunded');
create type refund_reason as enum ('player_withdrew', 'host_removed', 'host_cancelled', 'postponed_opt_out', 'host_no_show', 'admin');
create type refund_status as enum ('pending', 'processed', 'failed');
create type payout_status as enum ('scheduled', 'on_hold', 'processing', 'paid', 'failed');
create type report_reason as enum ('fake', 'misleading', 'unsafe', 'other');
create type report_status as enum ('open', 'resolved', 'dismissed');
create type fixture_kind as enum ('fixtures', 'results');

-- ─────────────────────────────── Settings ───────────────────────────────
create table app_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);

insert into app_settings (key, value) values
  ('commission_rate_bps', '500'),
  ('commission_min_paise', '1500'),
  ('launch_offer_until', 'null'),
  ('payout_delay_working_days', '3'),
  ('complaint_window_hours', '48'),
  ('slot_hold_minutes', '10'),
  ('waitlist_offer_hours', '12'),
  ('postpone_refund_window_hours', '48');

-- ─────────────────────────────── People ───────────────────────────────
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null unique,
  date_of_birth date not null,
  gender gender not null,
  city text not null,
  state text not null,
  avatar_url text,
  is_admin boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- People a user can register (including themselves: is_self = true)
create table players (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  full_name text not null,
  date_of_birth date not null,
  gender gender not null,
  phone text,
  relation text,                         -- 'self', 'child', 'friend', 'partner', free text
  is_self boolean not null default false,
  created_at timestamptz not null default now()
);
create unique index players_one_self_per_owner on players(owner_id) where is_self;

create table hosts (
  id uuid primary key references profiles(id) on delete cascade,
  display_name text not null,
  bio text,
  contact_phone text not null,
  kyc_status kyc_status not null default 'not_started',
  pan_last4 text,
  bank_last4 text,
  gateway_account_id text,               -- Razorpay linked account id
  kyc_rejection_reason text,
  created_at timestamptz not null default now()
);

-- ─────────────────────────────── Events ───────────────────────────────
create table venues (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text not null,
  city text not null,
  state text not null,
  location geography(point, 4326) not null,
  google_place_id text,
  created_by uuid references profiles(id),
  created_at timestamptz not null default now()
);
create index venues_location_idx on venues using gist(location);

create table events (
  id uuid primary key default gen_random_uuid(),
  kind event_kind not null default 'tournament',
  sport sport not null default 'badminton',
  host_id uuid not null references hosts(id),
  venue_id uuid references venues(id),
  slug text not null unique,
  title text not null,
  description text,
  rules_text text,
  rules_pdf_url text,
  banner_url text,
  starts_at timestamptz,
  ends_at timestamptz,
  reporting_time text,
  registration_opens_at timestamptz,
  registration_closes_at timestamptz,
  open_to open_to not null default 'city',
  refund_preset refund_preset not null default 'standard',
  prize_details text,
  contact_phone text,
  whatsapp_link text,
  status event_status not null default 'draft',
  published_at timestamptz,
  postponed_at timestamptz,
  cancelled_at timestamptz,
  cancel_reason text,
  unpublish_reason text,
  -- denormalised from venue for fast search
  city text,
  state text,
  location geography(point, 4326),
  search_tsv tsvector,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint event_dates_valid check (
    starts_at is null or ends_at is null or starts_at <= ends_at
  ),
  constraint event_registration_valid check (
    registration_closes_at is null or starts_at is null or registration_closes_at <= starts_at
  )
);
create index events_location_idx on events using gist(location);
create index events_status_start_idx on events(status, starts_at);
create index events_city_idx on events(city);
create index events_search_idx on events using gin(search_tsv);

create table categories (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  event_type category_event_type not null,
  age_group age_group not null default 'open',
  skill_level skill_level not null default 'all',
  format match_format not null default 'knockout',
  scoring_note text,
  fee_paise integer not null default 0 check (fee_paise >= 0),
  max_entries integer not null check (max_entries >= 2),
  waitlist_enabled boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create index categories_event_idx on categories(event_id);

-- ─────────────────────────────── Registrations ───────────────────────────────
create table registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id),
  category_id uuid not null references categories(id),
  registered_by uuid not null references profiles(id),
  player_id uuid not null references players(id),
  partner_player_id uuid references players(id),       -- doubles only
  status registration_status not null,
  fee_paise integer not null check (fee_paise >= 0),    -- snapshot of category fee
  commission_paise integer not null default 0,          -- set when confirmed
  hold_expires_at timestamptz,
  waitlist_position integer,
  removal_reason removal_reason,
  removal_note text,
  confirmed_at timestamptz,
  withdrawn_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index registrations_category_status_idx on registrations(category_id, status);
create index registrations_registered_by_idx on registrations(registered_by);
create index registrations_event_idx on registrations(event_id);

-- ─────────────────────────────── Money ───────────────────────────────
create table payments (
  id uuid primary key default gen_random_uuid(),
  registration_id uuid not null references registrations(id),
  gateway text not null default 'razorpay',
  gateway_order_id text unique,
  gateway_payment_id text unique,
  amount_paise integer not null check (amount_paise > 0),
  gateway_fee_paise integer,
  status payment_status not null default 'created',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table refunds (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references payments(id),
  amount_paise integer not null check (amount_paise > 0),
  reason refund_reason not null,
  gateway_refund_id text unique,
  status refund_status not null default 'pending',
  created_at timestamptz not null default now(),
  processed_at timestamptz
);

create table payouts (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null unique references events(id),
  host_id uuid not null references hosts(id),
  entries_count integer not null,
  gross_paise integer not null,
  commission_paise integer not null,
  net_paise integer not null,
  status payout_status not null default 'scheduled',
  scheduled_for date not null,
  gateway_transfer_id text,
  hold_reason text,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

-- ─────────────────────────────── Content & ops ───────────────────────────────
create table announcements (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

create table fixtures (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  category_id uuid references categories(id) on delete cascade,
  kind fixture_kind not null,
  file_url text not null,
  note text,
  created_at timestamptz not null default now()
);

create table reports (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id),
  reporter_id uuid not null references profiles(id),
  reason report_reason not null,
  details text,
  status report_status not null default 'open',
  admin_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table device_tokens (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references profiles(id) on delete cascade,
  expo_push_token text not null unique,
  platform text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now()
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references profiles(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  data jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

-- ─────────────────────────────── Helpers ───────────────────────────────
create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from profiles where id = auth.uid()), false);
$$;

-- Keep events.city/state/location/search_tsv in sync with venue and title
create or replace function events_denormalise() returns trigger
language plpgsql as $$
begin
  if new.venue_id is not null then
    select v.city, v.state, v.location into new.city, new.state, new.location
    from venues v where v.id = new.venue_id;
  end if;
  new.search_tsv := to_tsvector('simple',
    coalesce(new.title, '') || ' ' ||
    coalesce((select display_name from hosts where id = new.host_id), '') || ' ' ||
    coalesce((select name from venues where id = new.venue_id), ''));
  new.updated_at := now();
  return new;
end $$;

create trigger events_denormalise_trg
before insert or update on events
for each row execute function events_denormalise();

-- Hosts cannot change their own KYC fields; only Edge Functions (service role) or admins can
create or replace function hosts_protect_kyc() returns trigger
language plpgsql as $$
begin
  if auth.role() <> 'service_role' and not is_admin() then
    if new.kyc_status is distinct from old.kyc_status
       or new.pan_last4 is distinct from old.pan_last4
       or new.bank_last4 is distinct from old.bank_last4
       or new.gateway_account_id is distinct from old.gateway_account_id
       or new.kyc_rejection_reason is distinct from old.kyc_rejection_reason then
      raise exception 'KYC fields can only be changed by the KYC process';
    end if;
  end if;
  return new;
end $$;

create trigger hosts_protect_kyc_trg
before update on hosts
for each row execute function hosts_protect_kyc();

-- Host entries list: hosts cannot read players directly, so expose only what they need
create or replace function host_event_entries(p_event_id uuid)
returns table (
  registration_id uuid,
  category_id uuid,
  status registration_status,
  player_name text,
  player_gender gender,
  player_dob date,
  partner_name text,
  partner_gender gender,
  partner_dob date,
  registrant_phone text,
  fee_paise integer,
  created_at timestamptz
)
language sql stable security definer set search_path = public as $$
  select r.id, r.category_id, r.status,
         p.full_name, p.gender, p.date_of_birth,
         pp.full_name, pp.gender, pp.date_of_birth,
         pr.phone, r.fee_paise, r.created_at
  from registrations r
  join events e on e.id = r.event_id
  join players p on p.id = r.player_id
  left join players pp on pp.id = r.partner_player_id
  join profiles pr on pr.id = r.registered_by
  where r.event_id = p_event_id
    and (e.host_id = auth.uid() or is_admin())
  order by r.created_at;
$$;

-- ─────────────────────────────── Row Level Security ───────────────────────────────
alter table app_settings enable row level security;
alter table profiles enable row level security;
alter table players enable row level security;
alter table hosts enable row level security;
alter table venues enable row level security;
alter table events enable row level security;
alter table categories enable row level security;
alter table registrations enable row level security;
alter table payments enable row level security;
alter table refunds enable row level security;
alter table payouts enable row level security;
alter table announcements enable row level security;
alter table fixtures enable row level security;
alter table reports enable row level security;
alter table device_tokens enable row level security;
alter table notifications enable row level security;

-- Settings: readable by all signed-in users, writable by admins
create policy settings_read on app_settings for select using (auth.role() = 'authenticated');
create policy settings_admin on app_settings for all using (is_admin()) with check (is_admin());

-- Profiles: own row; admins all
create policy profiles_self on profiles for all using (id = auth.uid()) with check (id = auth.uid() and is_admin = false);
create policy profiles_admin on profiles for all using (is_admin()) with check (is_admin());

-- Players: owner only (hosts read via registrations view in Edge Functions)
create policy players_owner on players for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy players_admin on players for select using (is_admin());

-- Hosts: public read of display fields happens through events; owner manages own row (KYC fields set only by Edge Functions)
create policy hosts_read on hosts for select using (true);
create policy hosts_owner_insert on hosts for insert with check (id = auth.uid() and kyc_status = 'not_started');
create policy hosts_owner_update on hosts for update using (id = auth.uid());
create policy hosts_admin on hosts for all using (is_admin()) with check (is_admin());

-- Venues: anyone can read; signed-in users can create
create policy venues_read on venues for select using (true);
create policy venues_insert on venues for insert with check (created_by = auth.uid());

-- Events: public sees published/postponed/cancelled/completed; host sees and edits own; admin all
create policy events_public_read on events for select
  using (status in ('published', 'postponed', 'cancelled', 'completed'));
create policy events_host_all on events for all
  using (host_id = auth.uid()) with check (host_id = auth.uid());
create policy events_admin on events for all using (is_admin()) with check (is_admin());

-- Categories follow their event
create policy categories_public_read on categories for select
  using (exists (select 1 from events e where e.id = event_id and e.status in ('published', 'postponed', 'cancelled', 'completed')));
create policy categories_host_all on categories for all
  using (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()))
  with check (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()));
create policy categories_admin on categories for all using (is_admin()) with check (is_admin());

-- Registrations: registrant reads own; host reads entries of own events; writes only via Edge Functions (service role)
create policy registrations_registrant_read on registrations for select using (registered_by = auth.uid());
create policy registrations_host_read on registrations for select
  using (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()));
create policy registrations_admin on registrations for all using (is_admin()) with check (is_admin());

-- Payments / refunds: registrant reads own; admin all; writes via Edge Functions only
create policy payments_registrant_read on payments for select
  using (exists (select 1 from registrations r where r.id = registration_id and r.registered_by = auth.uid()));
create policy payments_admin on payments for all using (is_admin()) with check (is_admin());
create policy refunds_registrant_read on refunds for select
  using (exists (select 1 from payments p join registrations r on r.id = p.registration_id
                 where p.id = payment_id and r.registered_by = auth.uid()));
create policy refunds_admin on refunds for all using (is_admin()) with check (is_admin());

-- Payouts: host reads own; admin all
create policy payouts_host_read on payouts for select using (host_id = auth.uid());
create policy payouts_admin on payouts for all using (is_admin()) with check (is_admin());

-- Announcements & fixtures: public read for visible events; host writes own
create policy announcements_read on announcements for select
  using (exists (select 1 from events e where e.id = event_id and e.status in ('published', 'postponed', 'cancelled', 'completed')));
create policy announcements_host on announcements for all
  using (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()))
  with check (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()));
create policy fixtures_read on fixtures for select
  using (exists (select 1 from events e where e.id = event_id and e.status in ('published', 'postponed', 'cancelled', 'completed')));
create policy fixtures_host on fixtures for all
  using (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()))
  with check (exists (select 1 from events e where e.id = event_id and e.host_id = auth.uid()));

-- Reports: reporter creates and reads own; admin all
create policy reports_insert on reports for insert with check (reporter_id = auth.uid());
create policy reports_own_read on reports for select using (reporter_id = auth.uid());
create policy reports_admin on reports for all using (is_admin()) with check (is_admin());

-- Device tokens & notifications: own rows
create policy device_tokens_own on device_tokens for all using (profile_id = auth.uid()) with check (profile_id = auth.uid());
create policy notifications_own on notifications for select using (profile_id = auth.uid());
create policy notifications_own_update on notifications for update using (profile_id = auth.uid());

create extension if not exists postgis with schema extensions;
create extension if not exists pgcrypto with schema extensions;

create type public.app_role as enum ('user', 'admin', 'super_admin');
create type public.account_status as enum ('active', 'suspended');
create type public.record_status as enum ('active', 'archived');
create type public.verification_status as enum ('draft', 'pending_verification', 'verified', 'rejected', 'archived');
create type public.path_type as enum ('pedestrian', 'road', 'covered_walkway', 'stairs', 'ramp', 'other');
create type public.routing_node_type as enum ('junction', 'entrance', 'gate', 'endpoint', 'other');
create type public.import_status as enum ('previewed', 'committed', 'rejected', 'failed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar_url text,
  role public.app_role not null default 'user',
  status public.account_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.campuses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  center extensions.geometry(Point,4326),
  boundary extensions.geometry(MultiPolygon,4326),
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index campuses_center_gix on public.campuses using gist(center);
create index campuses_boundary_gix on public.campuses using gist(boundary);

create table public.location_categories (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid references public.campuses(id) on delete cascade,
  name text not null,
  slug text not null,
  description text,
  marker_color text not null default '#2563EB' check (marker_color ~ '^#[0-9A-Fa-f]{6}$'),
  icon_key text,
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique nulls not distinct (campus_id, slug)
);

create table public.locations (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete restrict,
  category_id uuid references public.location_categories(id) on delete set null,
  name text not null,
  slug text not null,
  description text,
  building_code text,
  address_description text,
  point extensions.geometry(Point,4326),
  footprint extensions.geometry(MultiPolygon,4326),
  opening_hours jsonb,
  contact_info jsonb,
  accessibility_info jsonb,
  status public.record_status not null default 'active',
  verification_status public.verification_status not null default 'draft',
  data_source text,
  last_verified_at timestamptz,
  created_by uuid references public.profiles(id) on delete set null,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (campus_id,slug),
  constraint location_verified_timestamp check (verification_status <> 'verified' or last_verified_at is not null)
);
create index locations_campus_state_idx on public.locations(campus_id,status,verification_status);
create index locations_point_gix on public.locations using gist(point);
create index locations_footprint_gix on public.locations using gist(footprint);
create index locations_name_fts on public.locations using gin(to_tsvector('simple', coalesce(name,'') || ' ' || coalesce(description,'')));

create table public.location_entrances (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations(id) on delete cascade,
  name text,
  point extensions.geometry(Point,4326) not null,
  accessibility_status text not null default 'unknown' check (accessibility_status in ('unknown','accessible','restricted','inaccessible')),
  verification_status public.verification_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index location_entrances_point_gix on public.location_entrances using gist(point);

create table public.routing_nodes (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete cascade,
  point extensions.geometry(Point,4326) not null,
  node_type public.routing_node_type not null default 'junction',
  verification_status public.verification_status not null default 'draft',
  created_at timestamptz not null default now()
);
create index routing_nodes_campus_idx on public.routing_nodes(campus_id);
create index routing_nodes_point_gix on public.routing_nodes using gist(point);

create table public.path_segments (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete cascade,
  name text,
  segment_type public.path_type not null default 'pedestrian',
  path extensions.geometry(LineString,4326) not null,
  start_node_id uuid references public.routing_nodes(id) on delete restrict,
  end_node_id uuid references public.routing_nodes(id) on delete restrict,
  distance_m numeric(12,2) generated always as (extensions.st_length(path::extensions.geography)) stored,
  accessibility_status text not null default 'unknown' check (accessibility_status in ('unknown','accessible','restricted','inaccessible')),
  surface_type text,
  verification_status public.verification_status not null default 'draft',
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (start_node_id is null or end_node_id is null or start_node_id <> end_node_id)
);
create index path_segments_campus_idx on public.path_segments(campus_id,status,verification_status);
create index path_segments_geometry_gix on public.path_segments using gist(path);

create table public.routing_edges (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete cascade,
  start_node_id uuid not null references public.routing_nodes(id) on delete cascade,
  end_node_id uuid not null references public.routing_nodes(id) on delete cascade,
  path_segment_id uuid not null references public.path_segments(id) on delete cascade,
  distance_m numeric(12,2) not null check (distance_m > 0),
  traversal_cost numeric(14,4) not null check (traversal_cost > 0),
  accessibility_status text not null default 'unknown' check (accessibility_status in ('unknown','accessible','restricted','inaccessible')),
  is_directional boolean not null default false,
  status public.record_status not null default 'active',
  unique(path_segment_id,start_node_id,end_node_id),
  check(start_node_id <> end_node_id)
);
create index routing_edges_start_idx on public.routing_edges(campus_id,start_node_id) where status='active';
create index routing_edges_end_idx on public.routing_edges(campus_id,end_node_id) where status='active';

create table public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  location_id uuid not null references public.locations(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,location_id)
);
create table public.location_reports (
  id uuid primary key default gen_random_uuid(),
  location_id uuid references public.locations(id) on delete set null,
  campus_id uuid not null references public.campuses(id) on delete cascade,
  submitted_by uuid references public.profiles(id) on delete set null,
  report_type text not null check(report_type in ('incorrect_location','closed','accessibility','missing','other')),
  details text not null,
  status text not null default 'pending' check(status in ('pending','reviewing','resolved','rejected')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by uuid references public.profiles(id) on delete set null
);
create table public.data_import_batches (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id) on delete restrict,
  source_name text not null,
  status public.import_status not null default 'previewed',
  feature_count integer not null default 0 check(feature_count >= 0),
  accepted_count integer not null default 0 check(accepted_count >= 0),
  rejected_count integer not null default 0 check(rejected_count >= 0),
  validation_report jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  committed_at timestamptz
);
create table public.location_verifications (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations(id) on delete cascade,
  verified_by uuid not null references public.profiles(id) on delete restrict,
  result public.verification_status not null check(result in ('verified','rejected')),
  notes text,
  created_at timestamptz not null default now()
);
create table public.admin_activity (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  campus_id uuid references public.campuses(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create function public.current_app_role() returns public.app_role
language sql stable security definer set search_path = ''
as $$ select role from public.profiles where id=(select auth.uid()) and status='active' $$;
create function public.create_profile_for_auth_user() returns trigger
language plpgsql security definer set search_path = ''
as $$ begin insert into public.profiles(id,full_name,avatar_url) values (new.id, new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'avatar_url'); return new; end $$;
create trigger auth_user_profile after insert on auth.users for each row execute function public.create_profile_for_auth_user();
create function public.touch_updated_at() returns trigger language plpgsql set search_path = ''
as $$ begin new.updated_at=now(); return new; end $$;
create trigger profiles_touch before update on public.profiles for each row execute function public.touch_updated_at();
create trigger campuses_touch before update on public.campuses for each row execute function public.touch_updated_at();
create trigger categories_touch before update on public.location_categories for each row execute function public.touch_updated_at();
create trigger locations_touch before update on public.locations for each row execute function public.touch_updated_at();
create trigger entrances_touch before update on public.location_entrances for each row execute function public.touch_updated_at();
create trigger paths_touch before update on public.path_segments for each row execute function public.touch_updated_at();

alter table public.profiles enable row level security;
alter table public.campuses enable row level security;
alter table public.location_categories enable row level security;
alter table public.locations enable row level security;
alter table public.location_entrances enable row level security;
alter table public.routing_nodes enable row level security;
alter table public.path_segments enable row level security;
alter table public.routing_edges enable row level security;
alter table public.favorites enable row level security;
alter table public.location_reports enable row level security;
alter table public.data_import_batches enable row level security;
alter table public.location_verifications enable row level security;
alter table public.admin_activity enable row level security;

create policy "Read active campuses" on public.campuses for select to anon,authenticated using(status='active');
create policy "Read active categories" on public.location_categories for select to anon,authenticated using(status='active');
create policy "Read verified locations" on public.locations for select to anon,authenticated using(status='active' and verification_status='verified');
create policy "Read verified entrances" on public.location_entrances for select to anon,authenticated using(verification_status='verified');
create policy "Read verified paths" on public.path_segments for select to anon,authenticated using(status='active' and verification_status='verified');
create policy "Users read own profile" on public.profiles for select to authenticated using(id=(select auth.uid()) or (select public.current_app_role()) in ('admin','super_admin'));
create policy "Users update own profile without role change" on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()) and role=(select public.current_app_role()));
create policy "Users manage own favorites" on public.favorites for all to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy "Users submit reports" on public.location_reports for insert to authenticated with check(submitted_by=(select auth.uid()));
create policy "Users read reports" on public.location_reports for select to authenticated using(submitted_by=(select auth.uid()) or (select public.current_app_role()) in ('admin','super_admin'));

create policy "Admins manage campuses" on public.campuses for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage categories" on public.location_categories for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage locations" on public.locations for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage entrances" on public.location_entrances for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage routing nodes" on public.routing_nodes for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage paths" on public.path_segments for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage edges" on public.routing_edges for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage imports" on public.data_import_batches for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins manage verifications" on public.location_verifications for all to authenticated using((select public.current_app_role()) in ('admin','super_admin')) with check((select public.current_app_role()) in ('admin','super_admin'));
create policy "Admins read activity" on public.admin_activity for select to authenticated using((select public.current_app_role()) in ('admin','super_admin'));

grant usage on schema public to anon,authenticated;
grant select on public.campuses,public.location_categories,public.locations,public.location_entrances,public.path_segments to anon,authenticated;
grant select,insert,update,delete on public.favorites to authenticated;
grant select,insert on public.location_reports to authenticated;
grant select on public.profiles to authenticated;
grant update on public.profiles to authenticated;
grant all on public.campuses,public.location_categories,public.locations,public.location_entrances,public.routing_nodes,public.path_segments,public.routing_edges,public.data_import_batches,public.location_verifications,public.admin_activity to authenticated;

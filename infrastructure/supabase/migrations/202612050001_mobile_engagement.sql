create table if not exists public.location_reviews (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations(id) on delete cascade,
  campus_id uuid references public.campuses(id) on delete set null,
  author_id uuid not null references auth.users(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  title text,
  body text,
  recommended boolean not null default false,
  status text not null default 'published' check (status in ('published', 'hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.location_sponsorships (
  id uuid primary key default gen_random_uuid(),
  campus_id uuid not null references public.campuses(id) on delete cascade,
  location_id uuid not null references public.locations(id) on delete cascade,
  label text not null,
  image_url text,
  destination_url text,
  priority integer not null default 0,
  status text not null default 'active' check (status in ('active', 'paused', 'expired')),
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists location_reviews_location_idx
  on public.location_reviews (location_id, created_at desc);
create index if not exists location_reviews_author_idx
  on public.location_reviews (author_id);
create index if not exists location_sponsorships_campus_idx
  on public.location_sponsorships (campus_id, priority desc);

alter table public.location_reviews enable row level security;
alter table public.location_sponsorships enable row level security;

create policy "Read published reviews"
  on public.location_reviews for select to anon, authenticated
  using (status = 'published');

create policy "Users insert own reviews"
  on public.location_reviews for insert to authenticated
  with check (author_id = (select auth.uid()));

create policy "Users update own reviews"
  on public.location_reviews for update to authenticated
  using (author_id = (select auth.uid()))
  with check (author_id = (select auth.uid()));

create policy "Users delete own reviews"
  on public.location_reviews for delete to authenticated
  using (author_id = (select auth.uid()));

create policy "Admins manage reviews"
  on public.location_reviews for all to authenticated
  using ((select public.current_app_role()) in ('admin', 'super_admin'))
  with check ((select public.current_app_role()) in ('admin', 'super_admin'));

create policy "Read active sponsorships"
  on public.location_sponsorships for select to anon, authenticated
  using (
    status = 'active'
    and (starts_at is null or starts_at <= now())
    and (ends_at is null or ends_at >= now())
  );

create policy "Admins manage sponsorships"
  on public.location_sponsorships for all to authenticated
  using ((select public.current_app_role()) in ('admin', 'super_admin'))
  with check ((select public.current_app_role()) in ('admin', 'super_admin'));

grant select on public.location_reviews, public.location_sponsorships to anon, authenticated;
grant insert, update, delete on public.location_reviews to authenticated;
grant all on public.location_reviews, public.location_sponsorships to authenticated;

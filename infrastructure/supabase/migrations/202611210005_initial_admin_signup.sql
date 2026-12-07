-- A private pending claim bridges a code-authorized Auth signup to a one-time
-- database role grant. No profile or role is seeded by this migration.
create table public.initial_admin_signup_claims (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);
alter table public.initial_admin_signup_claims enable row level security;
revoke all on public.initial_admin_signup_claims from public,anon,authenticated;
grant select,insert,update,delete on public.initial_admin_signup_claims to service_role;

create function public.complete_initial_admin_signup()
returns void language plpgsql security definer set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null then
    raise exception using errcode='42501', message='Authentication is required';
  end if;

  -- Serialize competing first-admin claims; at most one can win.
  perform pg_advisory_xact_lock(7401001,1);

  if not exists (
    select 1 from public.initial_admin_signup_claims c
    join public.profiles p on p.id=c.profile_id
    where c.profile_id=caller_id and c.expires_at>now() and p.status='active'
  ) then
    raise exception using errcode='42501', message='A valid initial administrator signup claim was not found';
  end if;

  if exists (
    select 1 from public.profile_roles r join public.profiles p on p.id=r.profile_id
    where r.role='super_admin' and r.revoked_at is null and p.status='active'
  ) then
    raise exception using errcode='23505', message='Initial administrator setup has already been completed';
  end if;

  insert into public.profile_roles(profile_id,role,granted_by)
  values(caller_id,'super_admin',caller_id);
  delete from public.initial_admin_signup_claims where profile_id=caller_id;
  delete from public.initial_admin_signup_claims where expires_at<=now();

  insert into public.admin_activity(actor_id,action,entity_type,entity_id,metadata)
  values(caller_id,'super_admin.initialized','profile',caller_id,jsonb_build_object('source','code_gated_auth_signup'));
end
$$;
revoke all on function public.complete_initial_admin_signup() from public,anon;
grant execute on function public.complete_initial_admin_signup() to authenticated;

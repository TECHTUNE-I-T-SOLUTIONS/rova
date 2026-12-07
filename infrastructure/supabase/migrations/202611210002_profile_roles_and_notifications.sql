-- Use one identity profile plus scoped role assignments; never trust user-editable metadata for roles.
create table public.profile_roles (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role public.app_role not null,
  campus_id uuid references public.campuses(id) on delete cascade,
  granted_by uuid references public.profiles(id) on delete set null,
  revoked_by uuid references public.profiles(id) on delete set null,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  constraint profile_role_scope check (
    (role = 'admin' and campus_id is not null) or
    (role = 'super_admin' and campus_id is null) or
    role = 'user'
  )
);
create unique index profile_roles_active_unique on public.profile_roles
  (profile_id, role, (coalesce(campus_id, '00000000-0000-0000-0000-000000000000'::uuid)))
  where revoked_at is null;
create index profile_roles_campus_role_idx on public.profile_roles(campus_id, role, profile_id) where revoked_at is null;
alter table public.profile_roles enable row level security;
revoke all on public.profile_roles from anon,authenticated;

-- Preserve existing user/admin assignments if the first schema was already applied.
insert into public.profile_roles(profile_id, role, campus_id)
select id, role, null from public.profiles
on conflict do nothing;

create or replace function public.current_app_role() returns public.app_role
language sql stable security definer set search_path = ''
as $$
  select case
    when p.status <> 'active' then null
    when exists (select 1 from public.profile_roles r where r.profile_id=p.id and r.revoked_at is null and r.role='super_admin') then 'super_admin'::public.app_role
    when exists (select 1 from public.profile_roles r where r.profile_id=p.id and r.revoked_at is null and r.role='admin') then 'admin'::public.app_role
    else 'user'::public.app_role
  end
  from public.profiles p where p.id=(select auth.uid())
$$;

create function public.has_campus_role(target_campus_id uuid, allowed_roles public.app_role[])
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join public.profile_roles r on r.profile_id=p.id
    where p.id=(select auth.uid()) and p.status='active'
      and r.revoked_at is null and r.role=any(allowed_roles)
      and (r.campus_id is null or r.campus_id=target_campus_id)
  )
$$;
revoke all on function public.current_app_role() from public, anon;
revoke all on function public.has_campus_role(uuid,public.app_role[]) from public, anon;
grant execute on function public.current_app_role() to authenticated;
grant execute on function public.has_campus_role(uuid,public.app_role[]) to authenticated;

create function public.ensure_default_user_role() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profile_roles(profile_id, role) values (new.id, 'user')
  on conflict do nothing;
  return new;
end
$$;
create trigger profile_create_default_role after insert on public.profiles
for each row execute function public.ensure_default_user_role();

drop policy "Users update own profile without role change" on public.profiles;
create policy "Users update own profile" on public.profiles for update to authenticated
using (id=(select auth.uid())) with check (id=(select auth.uid()));
revoke update on public.profiles from authenticated;
grant update(full_name, avatar_url) on public.profiles to authenticated;
revoke insert,delete on public.profiles from anon,authenticated;
revoke all on public.profiles from anon;
drop policy "Users read own profile" on public.profiles;
create policy "Users read own profile" on public.profiles for select to authenticated
using (id=(select auth.uid()) or (select public.current_app_role())='super_admin');
alter table public.profiles drop column role;

create policy "Users read own role assignments" on public.profile_roles for select to authenticated
using (profile_id=(select auth.uid()) or (select public.current_app_role())='super_admin');
grant select on public.profile_roles to authenticated;

create function public.grant_profile_role(target_profile_id uuid, target_role public.app_role, target_campus_id uuid default null)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  assignment_id uuid;
begin
  if not public.has_campus_role(null, array['super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Super Admin role required';
  end if;
  if target_role='admin' and target_campus_id is null then
    raise exception using errcode='22023', message='Admin roles require a campus scope';
  end if;
  if target_role='super_admin' and target_campus_id is not null then
    raise exception using errcode='22023', message='Super Admin roles are global';
  end if;
  if not exists (select 1 from public.profiles where id=target_profile_id and status='active') then
    raise exception using errcode='22023', message='Target profile does not exist or is suspended';
  end if;

  select id into assignment_id from public.profile_roles
  where profile_id=target_profile_id and role=target_role
    and campus_id is not distinct from target_campus_id and revoked_at is null;
  if assignment_id is null then
    insert into public.profile_roles(profile_id, role, campus_id, granted_by)
    values (target_profile_id, target_role, target_campus_id, (select auth.uid()))
    returning id into assignment_id;
  else
    update public.profile_roles set granted_by=(select auth.uid()), granted_at=now()
    where id=assignment_id;
  end if;

  insert into public.admin_activity(actor_id, campus_id, action, entity_type, entity_id, metadata)
  values ((select auth.uid()), target_campus_id, 'role.granted', 'profile', target_profile_id,
    jsonb_build_object('role', target_role, 'assignment_id', assignment_id));
  return assignment_id;
end
$$;

create function public.revoke_profile_role(assignment_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  assignment public.profile_roles%rowtype;
begin
  if not public.has_campus_role(null, array['super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Super Admin role required';
  end if;
  update public.profile_roles set revoked_at=now(), revoked_by=(select auth.uid())
  where id=assignment_id and revoked_at is null returning * into assignment;
  if assignment.id is null then
    raise exception using errcode='22023', message='Active role assignment was not found';
  end if;
  if assignment.role='super_admin' and not exists (
    select 1 from public.profile_roles r
    join public.profiles p on p.id=r.profile_id
    where r.role='super_admin' and r.revoked_at is null and p.status='active'
      and r.profile_id <> assignment.profile_id
  ) then
    raise exception using errcode='23514', message='The last active Super Admin role cannot be revoked';
  end if;
  insert into public.admin_activity(actor_id, campus_id, action, entity_type, entity_id, metadata)
  values ((select auth.uid()), assignment.campus_id, 'role.revoked', 'profile', assignment.profile_id,
    jsonb_build_object('role', assignment.role, 'assignment_id', assignment.id));
end
$$;
revoke all on function public.grant_profile_role(uuid,public.app_role,uuid) from public, anon;
revoke all on function public.revoke_profile_role(uuid) from public, anon;
grant execute on function public.grant_profile_role(uuid,public.app_role,uuid) to authenticated;
grant execute on function public.revoke_profile_role(uuid) to authenticated;

-- Replace broad global-admin policies with campus-scoped authorization.
drop policy "Admins manage campuses" on public.campuses;
drop policy "Admins manage categories" on public.location_categories;
drop policy "Admins manage locations" on public.locations;
drop policy "Admins manage entrances" on public.location_entrances;
drop policy "Admins manage routing nodes" on public.routing_nodes;
drop policy "Admins manage paths" on public.path_segments;
drop policy "Admins manage edges" on public.routing_edges;
drop policy "Admins manage imports" on public.data_import_batches;
drop policy "Admins manage verifications" on public.location_verifications;
drop policy "Admins read activity" on public.admin_activity;
drop policy "Users read reports" on public.location_reports;

create policy "Super Admins delete campuses" on public.campuses for delete to authenticated
using (public.has_campus_role(null,array['super_admin']::public.app_role[]));
create policy "Campus managers create campuses" on public.campuses for insert to authenticated
with check (public.has_campus_role(null,array['super_admin']::public.app_role[]));
create policy "Campus managers update campuses" on public.campuses for update to authenticated
using (public.has_campus_role(id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage categories" on public.location_categories for all to authenticated
using (public.has_campus_role(campus_id, array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id, array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage locations" on public.locations for all to authenticated
using (public.has_campus_role(campus_id, array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id, array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage entrances" on public.location_entrances for all to authenticated
using (exists (select 1 from public.locations l where l.id=location_id and public.has_campus_role(l.campus_id,array['admin','super_admin']::public.app_role[])))
with check (exists (select 1 from public.locations l where l.id=location_id and public.has_campus_role(l.campus_id,array['admin','super_admin']::public.app_role[])));
create policy "Campus managers manage routing nodes" on public.routing_nodes for all to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage paths" on public.path_segments for all to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage edges" on public.routing_edges for all to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage imports" on public.data_import_batches for all to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers manage verifications" on public.location_verifications for all to authenticated
using (exists (select 1 from public.locations l where l.id=location_id and public.has_campus_role(l.campus_id,array['admin','super_admin']::public.app_role[])))
with check (exists (select 1 from public.locations l where l.id=location_id and public.has_campus_role(l.campus_id,array['admin','super_admin']::public.app_role[])));
create policy "Campus managers read activity" on public.admin_activity for select to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));

create policy "Users read own reports and campus admins review" on public.location_reports for select to authenticated
using (submitted_by=(select auth.uid()) or public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
create policy "Campus managers update reports" on public.location_reports for update to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]))
with check (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
revoke all on public.location_reports from anon,authenticated;
grant select,insert on public.location_reports to authenticated;
grant update(status,resolved_at,resolved_by) on public.location_reports to authenticated;
create policy "Campus managers record activity" on public.admin_activity for insert to authenticated
with check (actor_id=(select auth.uid()) and public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));

create policy "Read verified routing nodes" on public.routing_nodes for select to anon,authenticated
using (verification_status='verified');
create policy "Read verified routing edges" on public.routing_edges for select to anon,authenticated
using (status='active' and exists(select 1 from public.path_segments s where s.id=path_segment_id and s.status='active' and s.verification_status='verified'));
grant select on public.routing_nodes,public.routing_edges to anon,authenticated;

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  campus_id uuid references public.campuses(id) on delete cascade,
  notification_type text not null check(notification_type in ('account_created','location_created','location_report_submitted','location_report_updated','location_verified','location_rejected')),
  title text not null,
  body text not null,
  entity_type text,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index notifications_recipient_created_idx on public.notifications(recipient_id,created_at desc);
create index notifications_unread_idx on public.notifications(recipient_id,created_at desc) where read_at is null;
alter table public.notifications enable row level security;
revoke all on public.notifications from anon,authenticated;
create policy "Users read own notifications" on public.notifications for select to authenticated
using(recipient_id=(select auth.uid()));
create policy "Users mark own notifications read" on public.notifications for update to authenticated
using(recipient_id=(select auth.uid())) with check(recipient_id=(select auth.uid()));
grant select on public.notifications to authenticated;
grant update(read_at) on public.notifications to authenticated;

create function public.enforce_location_verification() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if tg_op='INSERT' and new.verification_status='verified' then
    raise exception using errcode='23514', message='New locations cannot be inserted as verified';
  end if;
  if tg_op='UPDATE' and new.verification_status is distinct from old.verification_status
     and new.verification_status in ('verified','rejected') then
    if (select auth.uid()) is null or not public.has_campus_role(new.campus_id,array['admin','super_admin']::public.app_role[]) then
      raise exception using errcode='42501', message='Campus administrator authorization is required to verify a location';
    end if;
    new.updated_by=(select auth.uid());
    if new.verification_status='verified' then new.last_verified_at=now(); end if;
  end if;
  return new;
end
$$;
create trigger location_verification_guard before insert or update of verification_status on public.locations
for each row execute function public.enforce_location_verification();

create function public.record_location_verification() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.verification_status is distinct from old.verification_status
     and new.verification_status in ('verified','rejected') then
    insert into public.location_verifications(location_id,verified_by,result)
    values(new.id,new.updated_by,new.verification_status);
  end if;
  return new;
end
$$;
create trigger location_verification_audit after update of verification_status on public.locations
for each row execute function public.record_location_verification();

create function public.notify_campus_admins(
  target_campus_id uuid, notification_kind text, notification_title text, notification_body text,
  target_entity_type text, target_entity_id uuid, target_actor_id uuid default null
) returns void language plpgsql security definer set search_path = ''
as $$
declare admin_profile record;
begin
  for admin_profile in
    select distinct r.profile_id from public.profile_roles r
    join public.profiles p on p.id=r.profile_id
    where p.status='active' and r.revoked_at is null
      and r.role in ('admin','super_admin') and (r.campus_id is null or r.campus_id=target_campus_id)
  loop
    insert into public.notifications(recipient_id,actor_id,campus_id,notification_type,title,body,entity_type,entity_id)
    values(admin_profile.profile_id,target_actor_id,target_campus_id,notification_kind,notification_title,notification_body,target_entity_type,target_entity_id);
  end loop;
end
$$;
revoke all on function public.notify_campus_admins(uuid,text,text,text,text,uuid,uuid) from public,anon,authenticated;

create function public.notify_superadmins_of_signup() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.notifications(recipient_id,actor_id,notification_type,title,body,entity_type,entity_id)
  select distinct r.profile_id,new.id,'account_created','New account created','A new ROVA account needs review.','profile',new.id
  from public.profile_roles r join public.profiles p on p.id=r.profile_id
  where p.status='active' and r.revoked_at is null and r.role='super_admin';
  return new;
end
$$;
create trigger profile_signup_notify after insert on public.profiles for each row
execute function public.notify_superadmins_of_signup();

create function public.notify_on_location_insert() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform public.notify_campus_admins(new.campus_id,'location_created','Location record created','A new campus location record is ready for review.','location',new.id,new.created_by);
  return new;
end
$$;
create trigger location_insert_notify after insert on public.locations for each row execute function public.notify_on_location_insert();

create function public.notify_on_location_verification() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.verification_status is distinct from old.verification_status and new.created_by is not null
     and new.verification_status in ('verified','rejected') then
    insert into public.notifications(recipient_id,actor_id,campus_id,notification_type,title,body,entity_type,entity_id)
    values(new.created_by,new.updated_by,new.campus_id,
      case when new.verification_status='verified' then 'location_verified' else 'location_rejected' end,
      case when new.verification_status='verified' then 'Location verified' else 'Location needs changes' end,
      'A campus location you submitted has been ' || new.verification_status::text || '.',
      'location',new.id);
  end if;
  return new;
end
$$;
create trigger location_verification_notify after update of verification_status on public.locations
for each row execute function public.notify_on_location_verification();

create function public.notify_on_report_insert() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform public.notify_campus_admins(new.campus_id,'location_report_submitted','Campus report submitted','A user submitted a location report that needs review.','location_report',new.id,new.submitted_by);
  return new;
end
$$;
create trigger location_report_insert_notify after insert on public.location_reports
for each row execute function public.notify_on_report_insert();

create function public.notify_on_report_status() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.status is distinct from old.status and new.submitted_by is not null then
    insert into public.notifications(recipient_id,actor_id,campus_id,notification_type,title,body,entity_type,entity_id)
    values(new.submitted_by,new.resolved_by,new.campus_id,'location_report_updated','Report status updated',
      'Your campus location report status is now ' || new.status || '.','location_report',new.id);
  end if;
  return new;
end
$$;
create trigger location_report_status_notify after update of status on public.location_reports
for each row execute function public.notify_on_report_status();

create function public.enforce_report_status_actor() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.status is distinct from old.status then
    if (select auth.uid()) is null or not public.has_campus_role(new.campus_id,array['admin','super_admin']::public.app_role[]) then
      raise exception using errcode='42501', message='Campus administrator authorization is required to update a report';
    end if;
    new.resolved_by=(select auth.uid());
    if new.status in ('resolved','rejected') then new.resolved_at=now(); else new.resolved_at=null; end if;
  end if;
  return new;
end
$$;
create trigger location_report_status_guard before update of status on public.location_reports
for each row execute function public.enforce_report_status_actor();

create function public.set_profile_status(target_profile_id uuid, target_status public.account_status)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not public.has_campus_role(null,array['super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Super Admin role required';
  end if;
  if target_profile_id=(select auth.uid()) and target_status='suspended' then
    raise exception using errcode='23514', message='A Super Admin cannot suspend their own account';
  end if;
  if target_status='suspended' and exists (
    select 1 from public.profile_roles r join public.profiles p on p.id=r.profile_id
    where r.profile_id=target_profile_id and r.role='super_admin' and r.revoked_at is null and p.status='active'
      and not exists(select 1 from public.profile_roles other_role join public.profiles other_profile on other_profile.id=other_role.profile_id
        where other_role.role='super_admin' and other_role.revoked_at is null and other_profile.status='active'
          and other_role.profile_id<>target_profile_id)
  ) then
    raise exception using errcode='23514', message='The last active Super Admin account cannot be suspended';
  end if;
  update public.profiles set status=target_status where id=target_profile_id;
  if not found then raise exception using errcode='22023', message='Target profile does not exist'; end if;
  insert into public.admin_activity(actor_id,action,entity_type,entity_id,metadata)
  values((select auth.uid()),'profile.status_changed','profile',target_profile_id,jsonb_build_object('status',target_status));
end
$$;
revoke all on function public.set_profile_status(uuid,public.account_status) from public,anon;
grant execute on function public.set_profile_status(uuid,public.account_status) to authenticated;

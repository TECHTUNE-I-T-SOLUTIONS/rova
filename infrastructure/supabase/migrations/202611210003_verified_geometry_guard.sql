-- Coordinates are written through an authorization-checked PostGIS function.
-- Verified places must have a point so public search never publishes geometry-free records.
create or replace function public.enforce_location_verification() returns trigger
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
    if new.verification_status='verified' then
      if new.point is null then
        raise exception using errcode='23514', message='A location must have verified coordinates before publication';
      end if;
      new.last_verified_at=now();
    end if;
  end if;
  return new;
end
$$;

create function public.set_location_coordinates(
  target_location_id uuid, target_longitude double precision, target_latitude double precision
) returns void language plpgsql security definer set search_path = ''
as $$
declare
  location_campus_id uuid;
  campus_boundary extensions.geometry(MultiPolygon,4326);
  target_point extensions.geometry(Point,4326);
begin
  if (select auth.uid()) is null then
    raise exception using errcode='42501', message='Authentication is required';
  end if;
  if target_longitude is null or target_longitude not between -180 and 180
     or target_latitude is null or target_latitude not between -90 and 90 then
    raise exception using errcode='22023', message='Longitude and latitude are outside WGS 84 bounds';
  end if;
  select l.campus_id,c.boundary into location_campus_id,campus_boundary
  from public.locations l join public.campuses c on c.id=l.campus_id
  where l.id=target_location_id;
  if location_campus_id is null then
    raise exception using errcode='22023', message='Location record was not found';
  end if;
  if not public.has_campus_role(location_campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Campus administrator authorization is required';
  end if;
  target_point=extensions.st_setsrid(extensions.st_makepoint(target_longitude,target_latitude),4326);
  if campus_boundary is not null and not extensions.st_covers(campus_boundary,target_point) then
    raise exception using errcode='22023', message='Coordinates fall outside the campus boundary';
  end if;
  update public.locations set point=target_point,updated_by=(select auth.uid()) where id=target_location_id;
  insert into public.admin_activity(actor_id,campus_id,action,entity_type,entity_id,metadata)
  values((select auth.uid()),location_campus_id,'location.coordinates_updated','location',target_location_id,
    jsonb_build_object('longitude',target_longitude,'latitude',target_latitude));
end
$$;
revoke all on function public.set_location_coordinates(uuid,double precision,double precision) from public,anon;
grant execute on function public.set_location_coordinates(uuid,double precision,double precision) to authenticated;

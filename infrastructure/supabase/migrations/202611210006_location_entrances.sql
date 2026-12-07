create function public.create_location_entrance(
  target_location_id uuid,
  entrance_name text,
  target_longitude double precision,
  target_latitude double precision,
  target_accessibility_status text default 'unknown'
) returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  target_campus_id uuid;
  campus_boundary extensions.geometry(MultiPolygon,4326);
  entrance_point extensions.geometry(Point,4326);
  entrance_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception using errcode='42501', message='Authentication is required';
  end if;
  if target_longitude is null or target_longitude not between -180 and 180
     or target_latitude is null or target_latitude not between -90 and 90 then
    raise exception using errcode='22023', message='Longitude and latitude are outside WGS 84 bounds';
  end if;
  if target_accessibility_status not in ('unknown','accessible','restricted','inaccessible') then
    raise exception using errcode='22023', message='Invalid accessibility status';
  end if;
  select l.campus_id,c.boundary into target_campus_id,campus_boundary
  from public.locations l join public.campuses c on c.id=l.campus_id where l.id=target_location_id;
  if target_campus_id is null then
    raise exception using errcode='22023', message='Location record was not found';
  end if;
  if not public.has_campus_role(target_campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Campus administrator authorization is required';
  end if;
  entrance_point=extensions.st_setsrid(extensions.st_makepoint(target_longitude,target_latitude),4326);
  if campus_boundary is not null and not extensions.st_covers(campus_boundary,entrance_point) then
    raise exception using errcode='22023', message='Entrance coordinates fall outside the campus boundary';
  end if;
  insert into public.location_entrances(location_id,name,point,accessibility_status)
  values(target_location_id,nullif(btrim(entrance_name),''),entrance_point,target_accessibility_status)
  returning id into entrance_id;
  insert into public.admin_activity(actor_id,campus_id,action,entity_type,entity_id,metadata)
  values((select auth.uid()),target_campus_id,'location.entrance_created','location_entrance',entrance_id,jsonb_build_object('location_id',target_location_id));
  return entrance_id;
end
$$;
revoke all on function public.create_location_entrance(uuid,text,double precision,double precision,text) from public,anon;
grant execute on function public.create_location_entrance(uuid,text,double precision,double precision,text) to authenticated;

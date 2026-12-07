alter table public.data_import_batches add column source_data jsonb;

drop policy "Campus managers manage imports" on public.data_import_batches;
create policy "Campus managers read imports" on public.data_import_batches for select to authenticated
using (public.has_campus_role(campus_id,array['admin','super_admin']::public.app_role[]));
revoke all on public.data_import_batches from anon,authenticated;
grant select on public.data_import_batches to authenticated;

-- The browser submits a preview through this user-authenticated RPC. Payload
-- validation and authorization are repeated when the batch is committed.
create function public.create_geojson_import_preview(
  target_campus_id uuid,
  source_name text,
  source_data jsonb,
  preview_report jsonb
) returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  batch_id uuid;
  feature_total integer;
  reject_total integer;
begin
  if (select auth.uid()) is null or not public.has_campus_role(target_campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Campus administrator authorization is required';
  end if;
  if length(btrim(source_name)) not between 1 and 180
     or octet_length(source_data::text)>5242880
     or jsonb_typeof(source_data)<>'object'
     or source_data->>'type'<>'FeatureCollection'
     or jsonb_typeof(source_data->'features')<>'array' then
    raise exception using errcode='22023', message='The GeoJSON preview is invalid or exceeds the 5 MB limit';
  end if;
  feature_total=jsonb_array_length(source_data->'features');
  if feature_total<1 or feature_total>2000 then
    raise exception using errcode='22023', message='A GeoJSON batch must contain between 1 and 2000 features';
  end if;
  reject_total=case when jsonb_typeof(preview_report->'errors')='array' then jsonb_array_length(preview_report->'errors') else feature_total end;
  reject_total=least(reject_total,feature_total);
  insert into public.data_import_batches(campus_id,uploaded_by,source_name,status,feature_count,accepted_count,rejected_count,validation_report,source_data)
  values(target_campus_id,(select auth.uid()),btrim(source_name),'previewed',feature_total,feature_total-reject_total,reject_total,
    coalesce(preview_report,'{}'::jsonb),source_data)
  returning id into batch_id;
  return batch_id;
end
$$;
revoke all on function public.create_geojson_import_preview(uuid,text,jsonb,jsonb) from public,anon;
grant execute on function public.create_geojson_import_preview(uuid,text,jsonb,jsonb) to authenticated;

create function public.commit_geojson_import_batch(target_batch_id uuid)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  batch public.data_import_batches%rowtype;
  feature_data jsonb;
  properties jsonb;
  geometry_data jsonb;
  geometry_kind text;
  feature_name text;
  feature_slug text;
  feature_number integer=0;
  imported_locations integer=0;
  imported_paths integer=0;
  imported_boundaries integer=0;
  imported_edges integer=0;
  target_geometry extensions.geometry;
  campus_boundary extensions.geometry(MultiPolygon,4326);
  target_point extensions.geometry(Point,4326);
  start_point extensions.geometry(Point,4326);
  end_point extensions.geometry(Point,4326);
  target_category_id uuid;
  start_node uuid;
  end_node uuid;
  path_id uuid;
  edge_distance numeric;
  segment_kind public.path_type;
  accessibility text;
  one_way boolean;
  total_features integer;
  boundary_features integer=0;
begin
  if (select auth.uid()) is null then
    raise exception using errcode='42501', message='Authentication is required';
  end if;
  select * into batch from public.data_import_batches where id=target_batch_id for update;
  if batch.id is null then raise exception using errcode='22023', message='Import batch was not found'; end if;
  if not public.has_campus_role(batch.campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501', message='Campus administrator authorization is required';
  end if;
  if batch.status<>'previewed' then raise exception using errcode='22023', message='Only a previewed import can be committed'; end if;
  if batch.source_data is null or octet_length(batch.source_data::text)>5242880
     or jsonb_typeof(batch.source_data)<>'object'
     or batch.source_data->>'type'<>'FeatureCollection'
     or jsonb_typeof(batch.source_data->'features')<>'array' then
    raise exception using errcode='22023', message='The stored GeoJSON batch is invalid';
  end if;
  total_features=jsonb_array_length(batch.source_data->'features');
  if total_features<1 or total_features>2000 then
    raise exception using errcode='22023', message='A GeoJSON batch must contain between 1 and 2000 features';
  end if;
  if batch.rejected_count>0 then raise exception using errcode='22023', message='Fix or remove rejected features before committing this batch'; end if;
  select c.boundary into campus_boundary from public.campuses c where c.id=batch.campus_id;

  for feature_data in select value from jsonb_array_elements(batch.source_data->'features') loop
    feature_number=feature_number+1;
    if jsonb_typeof(feature_data)<>'object' or feature_data->>'type'<>'Feature'
       or jsonb_typeof(feature_data->'properties')<>'object'
       or jsonb_typeof(feature_data->'geometry')<>'object' then
      raise exception using errcode='22023', message=format('Feature %s is not a valid GeoJSON Feature',feature_number);
    end if;
    properties=feature_data->'properties';
    geometry_data=feature_data->'geometry';
    geometry_kind=geometry_data->>'type';

    if geometry_kind='Point' then
      if coalesce(properties->>'rova_type','location')<>'location' then
        raise exception using errcode='22023', message=format('Feature %s Point must use rova_type=location',feature_number);
      end if;
      if jsonb_typeof(geometry_data->'coordinates')<>'array'
         or jsonb_array_length(geometry_data->'coordinates')<>2
         or jsonb_typeof(geometry_data->'coordinates'->0)<>'number'
         or jsonb_typeof(geometry_data->'coordinates'->1)<>'number' then
        raise exception using errcode='22023', message=format('Feature %s Point must have exactly two numeric WGS 84 coordinates',feature_number);
      end if;
      if (geometry_data->'coordinates'->>0)::double precision not between -180 and 180
         or (geometry_data->'coordinates'->>1)::double precision not between -90 and 90 then
        raise exception using errcode='22023', message=format('Feature %s coordinates are outside WGS 84 bounds',feature_number);
      end if;
      feature_name=btrim(coalesce(properties->>'name',''));
      feature_slug=btrim(coalesce(properties->>'slug',''));
      if length(feature_name) not between 2 and 140 or feature_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' or length(feature_slug)>140 then
        raise exception using errcode='22023', message=format('Feature %s location needs a name and a valid slug property',feature_number);
      end if;
      if exists(select 1 from public.locations l where l.campus_id=batch.campus_id and l.slug=feature_slug) then
        raise exception using errcode='23505', message=format('Feature %s slug already exists in this campus',feature_number);
      end if;
      target_geometry=extensions.st_setsrid(extensions.st_geomfromgeojson(geometry_data::text),4326);
      if not extensions.st_isvalid(target_geometry) then raise exception using errcode='22023', message=format('Feature %s Point geometry is invalid',feature_number); end if;
      if campus_boundary is not null and not extensions.st_covers(campus_boundary,target_geometry) then
        raise exception using errcode='22023', message=format('Feature %s falls outside the campus boundary',feature_number);
      end if;
      target_category_id=null;
      if nullif(properties->>'category_id','') is not null then
        begin target_category_id=(properties->>'category_id')::uuid;
        exception when others then raise exception using errcode='22023', message=format('Feature %s category_id must be a UUID',feature_number); end;
      end if;
      insert into public.locations(campus_id,category_id,name,slug,description,building_code,point,status,verification_status,data_source,created_by,updated_by)
      values(batch.campus_id,target_category_id,feature_name,feature_slug,nullif(properties->>'description',''),nullif(properties->>'building_code',''),
        target_geometry,'active','draft',batch.source_name,(select auth.uid()),(select auth.uid()));
      imported_locations=imported_locations+1;

    elsif geometry_kind='LineString' then
      if coalesce(properties->>'rova_type','path')<>'path' then
        raise exception using errcode='22023', message=format('Feature %s LineString must use rova_type=path',feature_number);
      end if;
      if jsonb_typeof(geometry_data->'coordinates')<>'array' or jsonb_array_length(geometry_data->'coordinates')<2 then
        raise exception using errcode='22023', message=format('Feature %s LineString needs at least two coordinates',feature_number);
      end if;
      if exists (
        select 1 from jsonb_array_elements(geometry_data->'coordinates') as positions(position)
        where case
          when jsonb_typeof(position)<>'array' then true
          when jsonb_array_length(position)<>2 then true
          when jsonb_typeof(position->0)<>'number' or jsonb_typeof(position->1)<>'number' then true
          else (position->>0)::double precision not between -180 and 180 or (position->>1)::double precision not between -90 and 90
        end
      ) then raise exception using errcode='22023', message=format('Feature %s contains an invalid WGS 84 coordinate',feature_number); end if;
      target_geometry=extensions.st_setsrid(extensions.st_geomfromgeojson(geometry_data::text),4326);
      if not extensions.st_isvalid(target_geometry) or extensions.st_npoints(target_geometry)<2 or extensions.st_length(target_geometry::extensions.geography)<=0 then
        raise exception using errcode='22023', message=format('Feature %s LineString geometry is invalid or has zero length',feature_number);
      end if;
      if campus_boundary is not null and not extensions.st_covers(campus_boundary,target_geometry) then
        raise exception using errcode='22023', message=format('Feature %s path falls outside the campus boundary',feature_number);
      end if;
      feature_name=nullif(btrim(coalesce(properties->>'name','')),'');
      begin segment_kind=coalesce(nullif(properties->>'segment_type',''),'pedestrian')::public.path_type;
      exception when others then raise exception using errcode='22023', message=format('Feature %s has an invalid segment_type',feature_number); end;
      accessibility=coalesce(nullif(properties->>'accessibility_status',''),'unknown');
      if accessibility not in ('unknown','accessible','restricted','inaccessible') then
        raise exception using errcode='22023', message=format('Feature %s has an invalid accessibility_status',feature_number);
      end if;
      begin one_way=coalesce((properties->>'oneway')::boolean,false);
      exception when others then raise exception using errcode='22023', message=format('Feature %s oneway must be true or false',feature_number); end;
      start_point=extensions.st_startpoint(target_geometry)::extensions.geometry(Point,4326);
      end_point=extensions.st_endpoint(target_geometry)::extensions.geometry(Point,4326);
      if extensions.st_equals(start_point,end_point) then raise exception using errcode='22023', message=format('Feature %s path has identical start and end points',feature_number); end if;
      select n.id into start_node from public.routing_nodes n where n.campus_id=batch.campus_id and extensions.st_dwithin(n.point::extensions.geography,start_point::extensions.geography,2) order by extensions.st_distance(n.point::extensions.geography,start_point::extensions.geography) limit 1;
      if start_node is null then insert into public.routing_nodes(campus_id,point,node_type,verification_status) values(batch.campus_id,start_point,'endpoint','draft') returning id into start_node; end if;
      select n.id into end_node from public.routing_nodes n where n.campus_id=batch.campus_id and extensions.st_dwithin(n.point::extensions.geography,end_point::extensions.geography,2) order by extensions.st_distance(n.point::extensions.geography,end_point::extensions.geography) limit 1;
      if end_node is null then insert into public.routing_nodes(campus_id,point,node_type,verification_status) values(batch.campus_id,end_point,'endpoint','draft') returning id into end_node; end if;
      if start_node=end_node then raise exception using errcode='22023', message=format('Feature %s endpoints resolve to the same routing node',feature_number); end if;
      edge_distance=extensions.st_length(target_geometry::extensions.geography)::numeric;
      insert into public.path_segments(campus_id,name,segment_type,path,start_node_id,end_node_id,accessibility_status,surface_type,verification_status,status)
      values(batch.campus_id,feature_name,segment_kind,target_geometry::extensions.geometry(LineString,4326),start_node,end_node,accessibility,nullif(properties->>'surface_type',''),'draft','active') returning id into path_id;
      insert into public.routing_edges(campus_id,start_node_id,end_node_id,path_segment_id,distance_m,traversal_cost,accessibility_status,is_directional)
      values(batch.campus_id,start_node,end_node,path_id,edge_distance,edge_distance,accessibility,one_way);
      imported_edges=imported_edges+1;
      if not one_way then
        insert into public.routing_edges(campus_id,start_node_id,end_node_id,path_segment_id,distance_m,traversal_cost,accessibility_status,is_directional)
        values(batch.campus_id,end_node,start_node,path_id,edge_distance,edge_distance,accessibility,false);
        imported_edges=imported_edges+1;
      end if;
      imported_paths=imported_paths+1;

    elsif geometry_kind in ('Polygon','MultiPolygon') then
      boundary_features=boundary_features+1;
      if total_features<>1 or coalesce(properties->>'rova_type','')<>'campus_boundary' then
        raise exception using errcode='22023', message='A campus boundary must be the only feature in its import batch and use rova_type=campus_boundary';
      end if;
      target_geometry=extensions.st_setsrid(extensions.st_geomfromgeojson(geometry_data::text),4326);
      if extensions.st_isempty(target_geometry) or not extensions.st_isvalid(target_geometry) or extensions.st_area(target_geometry::extensions.geography)<=0 then
        raise exception using errcode='22023', message='Campus boundary geometry is empty or invalid';
      end if;
      update public.campuses set boundary=extensions.st_multi(target_geometry)::extensions.geometry(MultiPolygon,4326) where id=batch.campus_id and boundary is null;
      if not found then raise exception using errcode='23505', message='A campus boundary already exists; replace it through an explicit GIS maintenance operation'; end if;
      imported_boundaries=imported_boundaries+1;
    else
      raise exception using errcode='22023', message=format('Feature %s has unsupported geometry type %s',feature_number,coalesce(geometry_kind,'null'));
    end if;
  end loop;

  update public.data_import_batches set status='committed',accepted_count=total_features,rejected_count=0,committed_at=now(),
    validation_report=coalesce(validation_report,'{}'::jsonb)||jsonb_build_object('committed_by',(select auth.uid()),'imported_locations',imported_locations,'imported_paths',imported_paths,'imported_boundaries',imported_boundaries,'created_routing_edges',imported_edges)
  where id=target_batch_id;
  insert into public.admin_activity(actor_id,campus_id,action,entity_type,entity_id,metadata)
  values((select auth.uid()),batch.campus_id,'geojson.import_committed','data_import_batch',target_batch_id,
    jsonb_build_object('locations',imported_locations,'paths',imported_paths,'boundaries',imported_boundaries,'routing_edges',imported_edges));
  return jsonb_build_object('batch_id',target_batch_id,'locations',imported_locations,'paths',imported_paths,'boundaries',imported_boundaries,'routing_edges',imported_edges);
end
$$;
revoke all on function public.commit_geojson_import_batch(uuid) from public,anon;
grant execute on function public.commit_geojson_import_batch(uuid) to authenticated;

create function public.set_path_segment_verification(target_path_id uuid,target_status public.verification_status)
returns void language plpgsql security definer set search_path = ''
as $$
declare target_campus_id uuid; path_start uuid; path_end uuid;
begin
  if (select auth.uid()) is null then raise exception using errcode='42501',message='Authentication is required'; end if;
  if target_status not in ('verified','rejected','pending_verification') then raise exception using errcode='22023',message='Invalid path verification state'; end if;
  select campus_id,start_node_id,end_node_id into target_campus_id,path_start,path_end from public.path_segments where id=target_path_id;
  if target_campus_id is null or not public.has_campus_role(target_campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501',message='Campus administrator authorization is required';
  end if;
  update public.path_segments set verification_status=target_status where id=target_path_id;
  if target_status='verified' then
    update public.routing_nodes set verification_status='verified' where id in (path_start,path_end);
  end if;
  insert into public.admin_activity(actor_id,campus_id,action,entity_type,entity_id,metadata)
  values((select auth.uid()),target_campus_id,'path.verification_changed','path_segment',target_path_id,jsonb_build_object('status',target_status));
end
$$;
revoke all on function public.set_path_segment_verification(uuid,public.verification_status) from public,anon;
grant execute on function public.set_path_segment_verification(uuid,public.verification_status) to authenticated;

create function public.export_campus_geojson(target_campus_id uuid)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare feature_collection jsonb;
begin
  if (select auth.uid()) is null or not public.has_campus_role(target_campus_id,array['admin','super_admin']::public.app_role[]) then
    raise exception using errcode='42501',message='Campus administrator authorization is required';
  end if;
  select jsonb_build_object('type','FeatureCollection','features',coalesce(jsonb_agg(features.feature order by features.feature_type,features.feature_name),'[]'::jsonb)) into feature_collection
  from (
    select jsonb_build_object('type','Feature','geometry',extensions.st_asgeojson(l.point)::jsonb,'properties',jsonb_build_object('rova_type','location','name',l.name,'slug',l.slug,'category_id',l.category_id,'building_code',l.building_code,'description',l.description,'verification_status',l.verification_status,'status',l.status)) as feature,'location'::text as feature_type,l.name as feature_name
    from public.locations l where l.campus_id=target_campus_id and l.point is not null
    union all
    select jsonb_build_object('type','Feature','geometry',extensions.st_asgeojson(p.path)::jsonb,'properties',jsonb_build_object('rova_type','path','name',p.name,'segment_type',p.segment_type,'accessibility_status',p.accessibility_status,'surface_type',p.surface_type,'verification_status',p.verification_status,'status',p.status)),'path',coalesce(p.name,'')
    from public.path_segments p where p.campus_id=target_campus_id
    union all
    select jsonb_build_object('type','Feature','geometry',extensions.st_asgeojson(c.boundary)::jsonb,'properties',jsonb_build_object('rova_type','campus_boundary','name',c.name,'slug',c.slug)),'boundary',c.name
    from public.campuses c where c.id=target_campus_id and c.boundary is not null
  ) as features;
  return feature_collection;
end
$$;
revoke all on function public.export_campus_geojson(uuid) from public,anon;
grant execute on function public.export_campus_geojson(uuid) to authenticated;

-- Require the review RPC to change imported path verification state.
revoke insert,update,delete on public.path_segments,public.routing_nodes,public.routing_edges from authenticated;
grant select on public.path_segments,public.routing_nodes,public.routing_edges to authenticated;

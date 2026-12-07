-- Keep a location and its selected category within the same campus boundary.
create function public.enforce_location_category_campus() returns trigger
language plpgsql set search_path = ''
as $$
declare
  category_campus_id uuid;
  category_status public.record_status;
begin
  if new.category_id is null then return new; end if;
  select campus_id,status into category_campus_id,category_status
  from public.location_categories where id=new.category_id;
  if not found then
    raise exception using errcode='23503', message='The selected location category does not exist';
  end if;
  if category_campus_id is not null and category_campus_id is distinct from new.campus_id then
    raise exception using errcode='23514', message='The category belongs to another campus';
  end if;
  if category_status <> 'active' and (tg_op='INSERT' or new.category_id is distinct from old.category_id) then
    raise exception using errcode='23514', message='An archived category cannot be assigned to a location';
  end if;
  return new;
end
$$;
create trigger location_category_campus_guard before insert or update of campus_id,category_id on public.locations
for each row execute function public.enforce_location_category_campus();

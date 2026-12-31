begin;
alter table public.visitors add column visiting_card_back_path text unique;
alter table public.visitors add constraint visitor_back_path_matches_visitor check (
  split_part(visiting_card_back_path, '/', 2) = id::text
  and visiting_card_back_path ~ '^([0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/){2}[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
  and (visiting_card_back_path is null or visiting_card_back_path is distinct from visiting_card_path)
);
grant insert (visiting_card_back_path), update (visiting_card_back_path) on public.visitors to authenticated;
create or replace function private.validate_visitor_write()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  path text;
begin
  if tg_op = 'UPDATE' then new.updated_at := clock_timestamp(); end if;
  foreach path in array array[new.visiting_card_path, new.visiting_card_back_path] loop
    if path is null then continue; end if;
    if tg_op = 'UPDATE' then
      if path is not distinct from old.visiting_card_path or path is not distinct from old.visiting_card_back_path then continue; end if;
    end if;
    if split_part(path, '/', 1) is distinct from auth.uid()::text
      or not exists (select 1 from storage.objects where bucket_id = 'visiting-cards' and name = path)
    then raise exception 'The visiting card must be uploaded before saving the record.' using errcode = '23514';
    end if;
  end loop;
  return new;
end;
$$;
revoke all on function private.validate_visitor_write() from public, anon, authenticated;
drop policy "Employees read linked cards and authorized drafts" on storage.objects;
drop policy "Authorized cleanup of unlinked cards" on storage.objects;
create policy "Employees read linked cards and authorized drafts"
on storage.objects for select to authenticated
using (
  bucket_id = 'visiting-cards' and (select public.is_employee())
  and storage.allow_any_operation(array[
  'storage.object.get_authenticated',
  'storage.object.sign',
  'storage.object.sign_many',
  'storage.object.delete_many'
])
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (select public.is_visitor_admin())
    or exists (
      select 1 from public.visitors v
      where v.visiting_card_path = storage.objects.name or v.visiting_card_back_path = storage.objects.name
         or (v.id::text = split_part(storage.objects.name, '/', 2)
             and v.created_by = (select auth.uid()))
    )
  )
);


create policy "Authorized cleanup of unlinked cards"
on storage.objects for delete to authenticated
using (
  bucket_id = 'visiting-cards' and (select public.is_employee())
  and storage.allow_only_operation('storage.object.delete_many')
  and not exists (
    select 1 from public.visitors v where v.visiting_card_path = storage.objects.name or v.visiting_card_back_path = storage.objects.name
  )
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (select public.is_visitor_admin())
    or exists (
      select 1 from public.visitors v
      where v.id::text = split_part(storage.objects.name, '/', 2)
        and v.created_by = (select auth.uid())
    )
  )
);

commit;

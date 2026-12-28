begin;

create schema if not exists private;

-- Only project administrators provision employee access in the SQL Editor.
create table private.employees (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'employee' check (role in ('employee', 'admin'))
);
alter table private.employees enable row level security;
revoke all on private.employees from public, anon, authenticated;

create function public.is_employee()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.employees where user_id = (select auth.uid())
  );
$$;

create function public.is_visitor_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.employees
    where user_id = (select auth.uid()) and role = 'admin'
  );
$$;

revoke all on function public.is_employee(), public.is_visitor_admin()
  from public, anon, authenticated;
grant execute on function public.is_employee(), public.is_visitor_admin()
  to authenticated;

create table public.visitors (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 200),
  organization text not null check (char_length(btrim(organization)) between 1 and 250),
  designation text not null default '' check (char_length(designation) <= 200),
  mobile text not null default '' check (
    char_length(mobile) <= 32 and (
      mobile = '' or regexp_replace(mobile, '[[:space:]().-]', '', 'g') ~ '^\+[1-9][0-9]{6,14}$'
    )
  ),
  email text not null default '' check (char_length(email) <= 254),
  country text not null check (country ~ '^[A-Z]{2}$'),
  visiting_card_path text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid not null default auth.uid() references auth.users(id),
  constraint visitor_card_path_matches_visitor check (
    split_part(visiting_card_path, '/', 2) = id::text
    and visiting_card_path ~ '^([0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/){2}[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
  )
);

create index visitors_newest_idx on public.visitors (created_at desc, id);
create index visitors_country_newest_idx on public.visitors (country, created_at desc, id);
create index visitors_created_by_idx on public.visitors (created_by);

-- Every new card reference must identify an uploaded object in the editor's
-- own upload folder. On edits without card replacement, keep the existing path.
create function private.validate_visitor_write()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    new.updated_at := clock_timestamp();
    if new.visiting_card_path is not distinct from old.visiting_card_path then
      return new;
    end if;
  end if;

  if split_part(new.visiting_card_path, '/', 1) is distinct from auth.uid()::text
     or not exists (
       select 1 from storage.objects
       where bucket_id = 'visiting-cards' and name = new.visiting_card_path
     ) then
    raise exception 'The visiting card must be uploaded before saving the record.'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

revoke all on function private.validate_visitor_write() from public, anon, authenticated;
create trigger visitors_validate_write
before insert or update on public.visitors
for each row execute function private.validate_visitor_write();

alter table public.visitors enable row level security;
revoke all on public.visitors from public, anon, authenticated;
grant select, delete on public.visitors to authenticated;
grant insert (id, name, organization, designation, mobile, email, country, visiting_card_path)
  on public.visitors to authenticated;
grant update (name, organization, designation, mobile, email, country, visiting_card_path)
  on public.visitors to authenticated;

create policy "Employees read shared visitors"
on public.visitors for select to authenticated
using ((select public.is_employee()));

create policy "Employees add visitors as themselves"
on public.visitors for insert to authenticated
with check ((select public.is_employee()) and created_by = (select auth.uid()));

create policy "Employees edit own visitors and admins edit all"
on public.visitors for update to authenticated
using (
  (select public.is_employee())
  and (created_by = (select auth.uid()) or (select public.is_visitor_admin()))
)
with check (
  (select public.is_employee())
  and (created_by = (select auth.uid()) or (select public.is_visitor_admin()))
);

create policy "Only admins delete visitors"
on public.visitors for delete to authenticated
using ((select public.is_visitor_admin()));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'visiting-cards', 'visiting-cards', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
);

-- Supabase manages RLS on storage.objects. Uploads and deletions use the
-- Storage API. The SQL below grants access to linked cards and cleanup paths.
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
      where v.visiting_card_path = storage.objects.name
         or (v.id::text = split_part(storage.objects.name, '/', 2)
             and v.created_by = (select auth.uid()))
    )
  )
);

create policy "Employees upload cards for their visitors"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'visiting-cards' and (select public.is_employee())
  and storage.allow_only_operation('storage.object.upload')
  and split_part(name, '/', 1) = (select auth.uid())::text
  and name ~ '^([0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/){2}[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
  and (
    (select public.is_visitor_admin())
    or not exists (
      select 1 from public.visitors v
      where v.id::text = split_part(storage.objects.name, '/', 2)
        and v.created_by <> (select auth.uid())
    )
  )
);

-- Linked cards must be replaced or unlinked before anyone can delete them.
create policy "Authorized cleanup of unlinked cards"
on storage.objects for delete to authenticated
using (
  bucket_id = 'visiting-cards' and (select public.is_employee())
  and storage.allow_only_operation('storage.object.delete_many')
  and not exists (
    select 1 from public.visitors v where v.visiting_card_path = storage.objects.name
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

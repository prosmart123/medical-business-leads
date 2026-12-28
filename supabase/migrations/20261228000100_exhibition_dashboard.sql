begin;

alter table public.visitors
  add column if not exists lead_priority text not null default 'normal'
    check (lead_priority in ('low', 'normal', 'high')),
  add column if not exists follow_up_status text not null default 'none'
    check (follow_up_status in ('none', 'pending', 'completed'));

grant insert (lead_priority, follow_up_status) on public.visitors to authenticated;
grant update (lead_priority, follow_up_status) on public.visitors to authenticated;

create table if not exists public.exhibition_settings (
  id integer primary key check (id = 1),
  name text not null check (char_length(btrim(name)) between 1 and 100)
);

insert into public.exhibition_settings (id, name)
values (1, 'WHX Dubai 2027')
on conflict (id) do nothing;

alter table public.exhibition_settings enable row level security;
revoke all on public.exhibition_settings from public, anon, authenticated;
grant select on public.exhibition_settings to authenticated;
grant update (name) on public.exhibition_settings to authenticated;

create policy "Employees read exhibition settings"
on public.exhibition_settings for select to authenticated
using ((select public.is_employee()));

create policy "Admins edit exhibition settings"
on public.exhibition_settings for update to authenticated
using ((select public.is_visitor_admin()))
with check ((select public.is_visitor_admin()));

commit;

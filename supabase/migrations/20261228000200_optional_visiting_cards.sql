begin;

-- A visitor can be registered manually without a card.
alter table public.visitors alter column visiting_card_path drop not null;

-- Retain the upload ownership and existence checks for every attached card.
-- Null is allowed, including when an authorized editor removes an attachment.
create or replace function private.validate_visitor_write()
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

  if new.visiting_card_path is null then
    return new;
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

commit;

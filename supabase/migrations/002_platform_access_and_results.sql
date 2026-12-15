alter table public.profiles add column if not exists email text;
alter table public.student_attempts add column if not exists attempt_key uuid;

update public.profiles p
set email = u.email
from auth.users u
where p.id = u.id and p.email is distinct from u.email;

update public.student_attempts
set attempt_key = gen_random_uuid()
where attempt_key is null;

alter table public.student_attempts alter column attempt_key set not null;
create unique index if not exists student_attempts_attempt_key_uidx
on public.student_attempts (attempt_key);
create unique index if not exists profiles_email_lower_uidx
on public.profiles (lower(email)) where email is not null;

create or replace function public.is_staff()
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.role in ('owner', 'director', 'teacher')
  );
$$;

create or replace function public.has_permission(permission_name text)
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and (
        p.role = 'owner'
        or permission_name = any(coalesce(p.permissions, '{}'::text[]))
      )
  );
$$;

revoke all on function public.is_staff() from public;
revoke all on function public.has_permission(text) from public;
grant execute on function public.is_staff() to authenticated;
grant execute on function public.has_permission(text) to authenticated;

create or replace function public.handle_staff_profile()
returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  assigned_role text := 'teacher';
begin
  if lower(coalesce(new.email, '')) = 'brraa.20@gmail.com'
     and new.email_confirmed_at is not null then
    assigned_role := 'owner';
  end if;

  insert into public.profiles (id, email, full_name, role)
  values (
    new.id,
    new.email,
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    assigned_role
  )
  on conflict (id) do update
  set email = excluded.email,
      role = case
        when lower(coalesce(excluded.email, '')) = 'brraa.20@gmail.com'
             and new.email_confirmed_at is not null then 'owner'
        when public.profiles.role = 'owner' then 'teacher'
        else public.profiles.role
      end,
      updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
after insert on auth.users
for each row execute function public.handle_staff_profile();

drop trigger if exists on_auth_user_confirmed_profile on auth.users;
create trigger on_auth_user_confirmed_profile
after update of email, email_confirmed_at on auth.users
for each row execute function public.handle_staff_profile();

insert into public.profiles (id, email, full_name, role)
select u.id, u.email, nullif(u.raw_user_meta_data ->> 'full_name', ''), 'owner'
from auth.users u
where lower(coalesce(u.email, '')) = 'brraa.20@gmail.com'
  and u.email_confirmed_at is not null
on conflict (id) do update
set email = excluded.email, role = 'owner', updated_at = now();

drop policy if exists "Users update own profile" on public.profiles;
drop policy if exists "Profiles are visible to staff" on public.profiles;
drop policy if exists "Users and managers read profiles" on public.profiles;
create policy "Users and managers read profiles" on public.profiles
for select to authenticated
using (id = (select auth.uid()) or public.has_permission('manage_staff'));

drop policy if exists "Staff manage questions" on public.questions;
drop policy if exists "Authorized staff manage questions" on public.questions;
create policy "Authorized staff manage questions" on public.questions
for all to authenticated
using (public.has_permission('manage_questions'))
with check (public.has_permission('manage_questions'));

drop policy if exists "Staff manage remediations" on public.remediations;
drop policy if exists "Authorized staff manage remediations" on public.remediations;
create policy "Authorized staff manage remediations" on public.remediations
for all to authenticated
using (public.has_permission('manage_remediations'))
with check (public.has_permission('manage_remediations'));

drop policy if exists "Staff manage support requests" on public.support_requests;
drop policy if exists "Anyone can submit support requests" on public.support_requests;
drop policy if exists "Public can track support requests" on public.support_requests;
drop policy if exists "Authorized staff read support requests" on public.support_requests;
drop policy if exists "Authorized staff update support requests" on public.support_requests;
drop policy if exists "Authorized staff delete support requests" on public.support_requests;
create policy "Authorized staff read support requests" on public.support_requests
for select to authenticated
using (public.has_permission('manage_support'));
create policy "Authorized staff update support requests" on public.support_requests
for update to authenticated
using (public.has_permission('manage_support'))
with check (public.has_permission('manage_support'));
create policy "Authorized staff delete support requests" on public.support_requests
for delete to authenticated
using (public.has_permission('manage_support'));

drop policy if exists "Staff read attempts" on public.student_attempts;
drop policy if exists "Anyone can read own named attempt" on public.student_attempts;
drop policy if exists "Authorized staff read attempts" on public.student_attempts;
create policy "Authorized staff read attempts" on public.student_attempts
for select to authenticated
using (public.has_permission('view_reports'));

create or replace function public.track_support_request(p_code text, p_requester_name text)
returns table (status text, solution text)
language sql stable security definer set search_path = '' as $$
  select r.status, r.solution
  from public.support_requests r
  where r.tracking_code = p_code
    and lower(trim(r.requester_name)) = lower(trim(p_requester_name))
  limit 1;
$$;

create or replace function public.submit_support_request(
  p_requester_name text,
  p_request_type text,
  p_topic text,
  p_details text,
  p_subject text default null,
  p_grade text default null
)
returns text
language plpgsql security definer set search_path = '' as $$
declare
  generated_code text;
  inserted_id bigint;
begin
  if length(trim(coalesce(p_requester_name, ''))) < 3
     or length(trim(coalesce(p_topic, ''))) < 2
     or length(trim(coalesce(p_details, ''))) < 5
     or p_request_type not in ('مشكلة', 'مقترح', 'استفسار') then
    raise exception 'بيانات طلب الدعم غير مكتملة';
  end if;

  loop
    inserted_id := null;
    generated_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    insert into public.support_requests (
      tracking_code, requester_name, request_type, subject, grade, topic, details
    ) values (
      generated_code, trim(p_requester_name), p_request_type, p_subject, p_grade,
      trim(p_topic), trim(p_details)
    ) on conflict (tracking_code) do nothing returning id into inserted_id;
    exit when inserted_id is not null;
  end loop;

  return generated_code;
end;
$$;

revoke all on function public.track_support_request(text, text) from public;
revoke all on function public.submit_support_request(text, text, text, text, text, text) from public;
grant execute on function public.track_support_request(text, text) to anon, authenticated;
grant execute on function public.submit_support_request(text, text, text, text, text, text) to anon, authenticated;
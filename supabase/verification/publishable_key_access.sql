select table_name
from information_schema.tables
where table_schema = 'public'
  and table_name in ('profiles', 'questions', 'remediations', 'support_requests', 'student_attempts');

select sequence_name
from information_schema.sequences
where sequence_schema = 'public';

select p.proname,
       pg_get_function_identity_arguments(p.oid) as arguments,
       pg_get_function_result(p.oid) as result,
       p.prosecdef as security_definer,
       p.proconfig
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('is_staff', 'has_permission', 'track_support_request', 'submit_support_request');

select tablename, policyname, roles, cmd, qual, with_check
from pg_policies
where schemaname = 'public';
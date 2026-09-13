-- 21 · Supabase 보안 린트 (읽기 전용)
-- 출처: supabase/splinter (Supabase 대시보드 Security Advisor 의 오픈소스 원본)
--       0013_rls_disabled_in_public · 0008_rls_enabled_no_policy · 0024_rls_policy_always_true
--       0028_anon_security_definer_function_executable · 0011_function_search_path_mutable · 0025_public_bucket_allows_listing
-- 사용법: 수동 모드에서 사용자 브라우저의 Supabase SQL Editor 에 §별로 붙여 실행하고 결과 화면을 읽는다.
--        아무것도 바꾸지 않는다. 각 §의 결과가 0행이면 통과.

-- §1 · C1 — RLS 가 꺼져 있고 anon/authenticated 가 읽을 수 있는 public 표
select n.nspname as schema, c.relname as "table", 'RLS 꺼짐' as problem
from pg_catalog.pg_class c
join pg_catalog.pg_namespace n on c.relnamespace = n.oid
where c.relkind = 'r'
  and not c.relrowsecurity
  and (pg_catalog.has_table_privilege('anon', c.oid, 'SELECT')
    or pg_catalog.has_table_privilege('authenticated', c.oid, 'SELECT'))
  and n.nspname = 'public';

-- §1b · C1 보조 — RLS 는 켰지만 정책이 하나도 없는 표 (막혀 있음 = 안전하지만, 의도인지 확인)
select n.nspname as schema, c.relname as "table", 'RLS 켜짐·정책 없음' as note
from pg_catalog.pg_class c
join pg_catalog.pg_namespace n on c.relnamespace = n.oid
where c.relkind = 'r' and c.relrowsecurity and n.nspname = 'public'
  and not exists (select 1 from pg_catalog.pg_policy p where p.polrelid = c.oid);

-- §2 · C2 — "누구나(true)" 정책. SELECT + USING(true) 는 공개 읽기 의도일 수 있어 제외
select schemaname, tablename, policyname, cmd, roles,
       qual as using_expr, with_check
from pg_catalog.pg_policies
where schemaname = 'public'
  and permissive = 'PERMISSIVE'
  and (roles = '{public}' or roles && array['anon','authenticated']::name[])
  and (
    (cmd in ('UPDATE','DELETE','ALL') and (qual is null or regexp_replace(lower(qual), '[\s()]', '', 'g') in ('true','1=1')))
    or (cmd in ('INSERT','UPDATE','ALL') and (with_check is null or regexp_replace(lower(with_check), '[\s()]', '', 'g') in ('true','1=1')))
  );

-- §3 · C3 — anon / authenticated 에 남아 있는 표 권한 (정책 없는 표에 남아 있으면 revoke 권고)
select grantee, table_name, string_agg(privilege_type, ',') as privileges
from information_schema.role_table_grants
where table_schema = 'public' and grantee in ('anon','authenticated')
group by grantee, table_name
order by table_name, grantee;

-- §4 · C4 — SECURITY DEFINER 함수를 anon 이 실행할 수 있음
select n.nspname as schema, p.proname as function, 'anon 실행 가능' as problem
from pg_catalog.pg_proc p
join pg_catalog.pg_namespace n on p.pronamespace = n.oid
where p.prosecdef
  and pg_catalog.has_function_privilege('anon', p.oid, 'EXECUTE')
  and n.nspname = 'public';

-- §4b · C4 — search_path 가 고정되지 않은 함수
select n.nspname as schema, p.proname as function, 'search_path 미고정' as problem
from pg_catalog.pg_proc p
join pg_catalog.pg_namespace n on p.pronamespace = n.oid
where n.nspname = 'public'
  and p.prokind = 'f'
  and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%');

-- §5 · C7 — public 버킷 (안에 개인정보가 있으면 실패)
select id as bucket, public, created_at
from storage.buckets
where public;

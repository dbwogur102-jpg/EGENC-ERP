-- ===== EG ERP 1.0.3: 가입 승인제 (여러 번 실행해도 안전) =====
-- 1) 사용자 정보 칸 추가
alter table public.erp_profiles add column if not exists is_admin   boolean     not null default false;
alter table public.erp_profiles add column if not exists approved   boolean     not null default false;
alter table public.erp_profiles add column if not exists email      text        not null default '';
alter table public.erp_profiles add column if not exists created_at timestamptz not null default now();

update public.erp_profiles p set email = u.email
  from auth.users u where u.id = p.id and p.email = '';

-- 2) 최초 관리자 지정 + 승인 (유재혁)
update public.erp_profiles p set is_admin = true, approved = true
  from auth.users u where u.id = p.id and u.email = 'jaehyuk@egenc.co.kr';

-- 3) 승인/관리자 여부 확인 함수
create or replace function public.erp_is_approved() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select approved from public.erp_profiles where id = auth.uid()), false)
$$;
create or replace function public.erp_is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin and approved from public.erp_profiles where id = auth.uid()), false)
$$;
grant execute on function public.erp_is_approved() to authenticated;
grant execute on function public.erp_is_admin() to authenticated;

-- 4) 데이터: 승인된 사람만 읽기/쓰기
drop policy if exists erp_docs_select on public.erp_docs;
drop policy if exists erp_docs_insert on public.erp_docs;
drop policy if exists erp_docs_update on public.erp_docs;
drop policy if exists erp_docs_delete on public.erp_docs;
create policy erp_docs_select on public.erp_docs for select to authenticated using (public.erp_is_approved());
create policy erp_docs_insert on public.erp_docs for insert to authenticated with check (public.erp_is_approved());
create policy erp_docs_update on public.erp_docs for update to authenticated using (public.erp_is_approved()) with check (public.erp_is_approved());
create policy erp_docs_delete on public.erp_docs for delete to authenticated using (public.erp_is_approved());

-- 5) 사용자 목록: 본인 것은 항상, 전체는 승인된 사람만
drop policy if exists erp_profiles_select on public.erp_profiles;
create policy erp_profiles_select on public.erp_profiles for select to authenticated
  using (id = auth.uid() or public.erp_is_approved());
revoke insert, update on public.erp_profiles from authenticated;
grant insert (id, name, email) on public.erp_profiles to authenticated;
grant update (name) on public.erp_profiles to authenticated;

-- 6) 관리자만 승인/관리자 변경 가능
create or replace function public.erp_set_user(p_id uuid, p_approved boolean, p_admin boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.erp_is_admin() then raise exception '관리자만 변경할 수 있습니다'; end if;
  if p_id = auth.uid() and (not p_approved or not p_admin) then
    raise exception '본인의 승인이나 관리자 권한은 해제할 수 없습니다';
  end if;
  update public.erp_profiles set approved = p_approved, is_admin = p_admin where id = p_id;
end $$;
revoke all on function public.erp_set_user(uuid, boolean, boolean) from public, anon;
grant execute on function public.erp_set_user(uuid, boolean, boolean) to authenticated;

-- 7) 관리자 화면 업로드(erp_app)도 관리자만
create table if not exists public.erp_app (
  id bigserial primary key, version text not null, html text not null,
  created_at timestamptz not null default now(), created_by uuid default auth.uid()
);
alter table public.erp_app enable row level security;
drop policy if exists erp_app_read on public.erp_app;
drop policy if exists erp_app_insert on public.erp_app;
create policy erp_app_read on public.erp_app for select to anon, authenticated using (true);
create policy erp_app_insert on public.erp_app for insert to authenticated with check (public.erp_is_admin());
grant select on public.erp_app to anon;

-- 확인: 아래 결과에 본인이 is_admin = true, approved = true 로 보이면 성공
select name, email, is_admin, approved from public.erp_profiles order by created_at;

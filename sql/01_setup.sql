-- ===== EG ERP 서버 기본 설정 (여러 번 실행해도 안전) =====
create table if not exists public.erp_docs (
  path text primary key, col text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid()
);
create index if not exists erp_docs_col_idx on public.erp_docs (col);
alter table public.erp_docs replica identity full;

create table if not exists public.erp_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default ''
);
alter table public.erp_docs enable row level security;
alter table public.erp_profiles enable row level security;

create or replace function public.erp_merge(p_path text, p_patch jsonb)
returns void language plpgsql security invoker as $$
begin
  update public.erp_docs
     set data = (data || (p_patch - 'stock'))
              || case when p_patch ? 'stock'
                      then jsonb_build_object('stock', coalesce(data->'stock','{}'::jsonb) || (p_patch->'stock'))
                      else '{}'::jsonb end,
         updated_at = now(), updated_by = auth.uid()
   where path = p_path;
  if not found then raise exception 'document not found: %', p_path; end if;
end $$;
grant execute on function public.erp_merge(text, jsonb) to authenticated;

do $$ begin
  alter publication supabase_realtime add table public.erp_docs;
exception when duplicate_object then null; end $$;
-- 이어서 02_approval.sql 을 실행하세요 (보안 규칙과 승인제)

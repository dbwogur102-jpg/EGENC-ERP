-- EG ERP: 관리자가 직원 비밀번호를 직접 재설정하는 기능
-- Supabase > SQL Editor 에 붙여 넣고 Run (한 번만)
create extension if not exists pgcrypto with schema extensions;

create or replace function public.erp_admin_set_password(p_id uuid, p_pw text)
returns void
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
begin
  if not public.erp_is_admin() then
    raise exception '관리자만 비밀번호를 재설정할 수 있습니다';
  end if;
  if p_pw is null or length(p_pw) < 8 then
    raise exception '비밀번호는 8자 이상이어야 합니다';
  end if;
  update auth.users
     set encrypted_password = extensions.crypt(p_pw, extensions.gen_salt('bf')),
         updated_at = now()
   where id = p_id;
  if not found then
    raise exception '사용자를 찾을 수 없습니다';
  end if;
end;
$$;

revoke all on function public.erp_admin_set_password(uuid, text) from public, anon;
grant execute on function public.erp_admin_set_password(uuid, text) to authenticated;

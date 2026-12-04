-- EG ERP: 전표 사진 첨부용 저장소
-- Supabase > SQL Editor 에 붙여 넣고 Run (한 번만)
-- 사진은 승인된 직원만 올리고, 보고, 지울 수 있습니다. 링크만으로는 볼 수 없는 비공개 저장소입니다.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('erp-photos', 'erp-photos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists erp_photos_select on storage.objects;
drop policy if exists erp_photos_insert on storage.objects;
drop policy if exists erp_photos_delete on storage.objects;

create policy erp_photos_select on storage.objects
  for select to authenticated
  using (bucket_id = 'erp-photos' and public.erp_is_approved());

create policy erp_photos_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'erp-photos' and public.erp_is_approved());

create policy erp_photos_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'erp-photos' and public.erp_is_approved());

-- 확인: 아래 결과에 erp-photos 한 줄이 public = false 로 보이면 성공
select id, public, file_size_limit from storage.buckets where id = 'erp-photos';

-- Storage "own folder" policies: compare the folder as text, not as a uuid.
--
-- The live project's bucket policies for avatars, product-images,
-- seller-documents and delivery-documents were written as
--
--   (storage.foldername(name))[1]::uuid = (select auth.uid()) or is_admin()
--
-- Postgres evaluates the cast whatever the other side of the OR says, so any
-- object whose first folder is not a uuid makes the whole statement fail with
--
--   invalid input syntax for type uuid: "bg-removed"   (SQLSTATE 22P02)
--
-- which Storage reports as a 400 "invalid parameter". That is what broke the
-- admin's batch background remover (it wrote to product-images/bg-removed/…)
-- and it would break anything else that ever uses a non-uuid folder, admin or
-- not. Comparing text with text has no failure mode: a foreign folder is
-- simply "not yours" and the policy falls through to is_admin() (or denies).
--
-- The policies are recreated with the same names, roles and intent; only the
-- comparison changes. Each is dropped first so the file replays cleanly on a
-- database that never had them.

-- avatars -------------------------------------------------------------------

drop policy if exists "avatars: own folder writes" on storage.objects;
create policy "avatars: own folder writes" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

drop policy if exists "avatars: own folder updates" on storage.objects;
create policy "avatars: own folder updates" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatars'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  )
  with check (
    bucket_id = 'avatars'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

drop policy if exists "avatars: own folder deletes" on storage.objects;
create policy "avatars: own folder deletes" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

-- product-images ------------------------------------------------------------

drop policy if exists "product images: own folder writes" on storage.objects;
create policy "product images: own folder writes" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'product-images'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

drop policy if exists "product images: own folder updates" on storage.objects;
create policy "product images: own folder updates" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'product-images'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  )
  with check (
    bucket_id = 'product-images'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

-- seller-documents ----------------------------------------------------------

drop policy if exists "seller documents: own folder writes" on storage.objects;
create policy "seller documents: own folder writes" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'seller-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller documents: own folder updates" on storage.objects;
create policy "seller documents: own folder updates" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'seller-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'seller-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller documents: own folder deletes" on storage.objects;
create policy "seller documents: own folder deletes" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'seller-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller documents: own or admin reads" on storage.objects;
create policy "seller documents: own or admin reads" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'seller-documents'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

-- delivery-documents --------------------------------------------------------

drop policy if exists "delivery documents: own folder writes" on storage.objects;
create policy "delivery documents: own folder writes" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'delivery-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "delivery documents: own folder updates" on storage.objects;
create policy "delivery documents: own folder updates" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'delivery-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'delivery-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "delivery documents: own folder deletes" on storage.objects;
create policy "delivery documents: own folder deletes" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'delivery-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "delivery documents: own or admin reads" on storage.objects;
create policy "delivery documents: own or admin reads" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'delivery-documents'
    and ((storage.foldername(name))[1] = (select auth.uid())::text
         or public.is_admin())
  );

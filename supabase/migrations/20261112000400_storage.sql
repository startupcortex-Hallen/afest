-- AFEST - 0004 - Storage: buckets, limites e políticas
-- Buckets públicos apenas para imagens de exibição. Anexos de chat são privados.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']),
  ('event-banners', 'event-banners', true, 8388608, array['image/jpeg', 'image/png', 'image/webp']),
  ('category-icons', 'category-icons', true, 2097152, array['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml']),
  ('chat-attachments', 'chat-attachments', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Leitura pública de imagens de exibição
drop policy if exists "afest_public_images_read" on storage.objects;
create policy "afest_public_images_read" on storage.objects
for select to anon, authenticated
using (bucket_id in ('avatars', 'event-banners', 'category-icons'));

-- Avatar: {auth.uid()}/arquivo
drop policy if exists "afest_avatar_insert" on storage.objects;
create policy "afest_avatar_insert" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "afest_avatar_update" on storage.objects;
create policy "afest_avatar_update" on storage.objects
for update to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "afest_avatar_delete" on storage.objects;
create policy "afest_avatar_delete" on storage.objects
for delete to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Banner do evento: {auth.uid()}/arquivo
drop policy if exists "afest_event_banner_insert" on storage.objects;
create policy "afest_event_banner_insert" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'event-banners'
  and (storage.foldername(name))[1] = auth.uid()::text
  and (public.is_organizador_aprovado() or public.is_admin())
);

drop policy if exists "afest_event_banner_update" on storage.objects;
create policy "afest_event_banner_update" on storage.objects
for update to authenticated
using (
  bucket_id = 'event-banners'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'event-banners'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "afest_event_banner_delete" on storage.objects;
create policy "afest_event_banner_delete" on storage.objects
for delete to authenticated
using (
  bucket_id = 'event-banners'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Ícones de categoria: somente admin
drop policy if exists "afest_category_icon_write" on storage.objects;
create policy "afest_category_icon_write" on storage.objects
for all to authenticated
using (bucket_id = 'category-icons' and public.is_admin())
with check (bucket_id = 'category-icons' and public.is_admin());

-- Anexos de chat: {conversa_id}/arquivo. Somente participantes.
drop policy if exists "afest_chat_attachment_read" on storage.objects;
create policy "afest_chat_attachment_read" on storage.objects
for select to authenticated
using (
  bucket_id = 'chat-attachments'
  and exists (
    select 1 from public.conversas c
    where c.id::text = (storage.foldername(name))[1]
      and (c.usuario_a = auth.uid() or c.usuario_b = auth.uid())
  )
);

drop policy if exists "afest_chat_attachment_insert" on storage.objects;
create policy "afest_chat_attachment_insert" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'chat-attachments'
  and exists (
    select 1 from public.conversas c
    where c.id::text = (storage.foldername(name))[1]
      and c.status = 'ativa'
      and (c.usuario_a = auth.uid() or c.usuario_b = auth.uid())
  )
);

drop policy if exists "afest_chat_attachment_delete" on storage.objects;
create policy "afest_chat_attachment_delete" on storage.objects
for delete to authenticated
using (
  bucket_id = 'chat-attachments'
  and owner_id = auth.uid()::text
);

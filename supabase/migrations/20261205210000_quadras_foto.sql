-- Foto da quadra enviada pelo proprietário.
--
-- O arquivo fica no bucket público "quadras" do Storage, em
-- "<id da quadra>/<arquivo>" (qualquer pessoa vê a foto pelo link, como a lista
-- de quadras), e o endereço público vai em quadras.foto_url. Só o dono da
-- quadra envia, troca ou apaga a foto dela.
--
-- Depende de 20261205200000_proprietario_cadastro.sql (e_dono_da_quadra).

alter table public.quadras
  add column if not exists foto_url text
  check (char_length(foto_url) <= 1000);

comment on column public.quadras.foto_url is
  'Endereço público da foto no bucket "quadras" do Storage; null usa a foto padrão do app.';

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'quadras',
  'quadras',
  true,
  5242880, -- 5 MB
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- "Este arquivo é de uma quadra minha?": a primeira pasta do caminho é o id
-- da quadra. Caminho fora do formato é recusado sem erro de conversão.
create or replace function public.e_dono_da_foto(p_caminho text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when (storage.foldername(p_caminho))[1]
         ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
      then public.e_dono_da_quadra(((storage.foldername(p_caminho))[1])::uuid)
    else false
  end;
$$;

revoke all on function public.e_dono_da_foto(text) from public, anon, service_role;
grant execute on function public.e_dono_da_foto(text) to authenticated;

create policy "quadras_fotos_publico_le" on storage.objects
  for select
  to anon, authenticated
  using (bucket_id = 'quadras');

create policy "quadras_fotos_dono_envia" on storage.objects
  for insert
  to authenticated
  with check (bucket_id = 'quadras' and (select public.e_dono_da_foto(name)));

create policy "quadras_fotos_dono_troca" on storage.objects
  for update
  to authenticated
  using (bucket_id = 'quadras' and (select public.e_dono_da_foto(name)))
  with check (bucket_id = 'quadras' and (select public.e_dono_da_foto(name)));

create policy "quadras_fotos_dono_apaga" on storage.objects
  for delete
  to authenticated
  using (bucket_id = 'quadras' and (select public.e_dono_da_foto(name)));

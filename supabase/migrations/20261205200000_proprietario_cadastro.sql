-- T66 (#113), mudança #112: o proprietário se cadastra pelo site e gerencia
-- só as próprias quadras. Documentação: docs/db/schema_bate_bola.md.
--
-- Antes: um espaço só; qualquer proprietário lia e alterava todas as quadras,
-- horários e reservas. Depois: cada quadra tem dono (proprietario_id) e as
-- policies do proprietário filtram por dono. O cliente continua vendo todas as
-- quadras ativas, de todos os espaços.

-- 1. Nome do espaço de cada proprietário -------------------------------------

alter table public.proprietarios
  add column nome_espaco text
    check (nome_espaco is null or char_length(btrim(nome_espaco)) between 2 and 80);

-- O cliente vê o nome do espaço no cartão da quadra.
create policy "proprietarios_publico_le" on public.proprietarios
  for select
  to anon, authenticated
  using (true);

grant select (user_id, nome_espaco) on public.proprietarios to anon, authenticated;

-- 2. Dono de cada quadra -----------------------------------------------------

alter table public.quadras
  add column proprietario_id uuid
    references public.proprietarios (user_id) on delete restrict;

-- Quadras que já existem ficam com o proprietário mais antigo.
update public.quadras
set proprietario_id = (
  select p.user_id from public.proprietarios p order by p.created_at, p.user_id limit 1
)
where proprietario_id is null;

alter table public.quadras
  alter column proprietario_id set default auth.uid(),
  alter column proprietario_id set not null;

create index quadras_proprietario_idx on public.quadras (proprietario_id);

-- Nome único por proprietário (antes: único no sistema inteiro).
drop index public.quadras_nome_unico;
create unique index quadras_nome_unico
  on public.quadras (proprietario_id, lower(btrim(nome)))
  where excluida_em is null;

-- 3. "Esta quadra é minha?" --------------------------------------------------

create or replace function public.e_dono_da_quadra(p_quadra_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.quadras q
    where q.id = p_quadra_id
      and q.proprietario_id = (select auth.uid())
  );
$$;

revoke all on function public.e_dono_da_quadra(uuid) from public, anon, service_role;
grant execute on function public.e_dono_da_quadra(uuid) to authenticated;

-- 4. Policies do proprietário filtrando por dono ----------------------------

drop policy "quadras_proprietario_tudo" on public.quadras;
create policy "quadras_proprietario_tudo" on public.quadras
  for all
  to authenticated
  using (proprietario_id = (select auth.uid()) and (select public.is_proprietario()))
  with check (proprietario_id = (select auth.uid()) and (select public.is_proprietario()));

drop policy "disponibilidades_proprietario_tudo" on public.disponibilidades;
create policy "disponibilidades_proprietario_tudo" on public.disponibilidades
  for all
  to authenticated
  using ((select public.e_dono_da_quadra(quadra_id)))
  with check ((select public.e_dono_da_quadra(quadra_id)));

drop policy "agendamentos_proprietario_le" on public.agendamentos;
create policy "agendamentos_proprietario_le" on public.agendamentos
  for select
  to authenticated
  using ((select public.e_dono_da_quadra(quadra_id)));

drop policy "agendamentos_proprietario_apaga" on public.agendamentos;
create policy "agendamentos_proprietario_apaga" on public.agendamentos
  for delete
  to authenticated
  using ((select public.e_dono_da_quadra(quadra_id)));

-- 5. Cadastro pelo site ------------------------------------------------------
-- A tela de cadastro chama auth.signUp com os metadados
-- { "tipo": "proprietario", "nome_espaco": "..." }. O gatilho cria a linha em
-- proprietarios na hora, mesmo que o Supabase peça confirmação de e-mail.

create or replace function public.criar_proprietario_no_cadastro()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.raw_user_meta_data ->> 'tipo' = 'proprietario' then
    insert into public.proprietarios (user_id, nome_espaco)
    values (new.id, nullif(btrim(new.raw_user_meta_data ->> 'nome_espaco'), ''))
    on conflict (user_id) do nothing;
  end if;
  return new;
end;
$$;

revoke all on function public.criar_proprietario_no_cadastro() from public, anon, authenticated, service_role;

create trigger proprietarios_criar_no_cadastro
  after insert on auth.users
  for each row
  execute function public.criar_proprietario_no_cadastro();

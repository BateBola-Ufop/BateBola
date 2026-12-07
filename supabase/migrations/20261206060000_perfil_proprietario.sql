-- "Meu perfil" do proprietário (Figma P25): nome completo e telefone da conta,
-- além do nome do espaço que já existia.
--
-- `nome_completo` e `telefone` ficam em `proprietarios`, mas não entram no
-- `grant select` público (que só expõe `user_id` e `nome_espaco`): o
-- proprietário lê e grava os próprios dados só pelas funções abaixo.
-- O telefone é o mesmo usado nas reservas (11 dígitos, só números); é por ele
-- que o histórico de jogos da conta é encontrado.

alter table public.proprietarios
  add column nome_completo text
    check (nome_completo is null or char_length(btrim(nome_completo)) between 2 and 80),
  add column telefone text
    check (telefone is null or telefone ~ '^[0-9]{10,11}$');

-- Dados do perfil de quem está logado. Sem linha em `proprietarios`, não
-- devolve nada.
create or replace function public.meu_perfil_proprietario()
returns table (nome_completo text, telefone text, nome_espaco text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.nome_completo, p.telefone, p.nome_espaco
  from public.proprietarios p
  where p.user_id = (select auth.uid());
$$;

-- Grava nome completo e telefone (os dois obrigatórios).
create or replace function public.salvar_perfil_proprietario(
  p_nome_completo text,
  p_telefone text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome_completo, ''));
  v_telefone text := regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g');
begin
  if not (select public.is_proprietario()) then
    raise exception 'Apenas proprietários podem alterar o perfil.' using errcode = '42501';
  end if;
  if char_length(v_nome) < 2 or char_length(v_nome) > 80 then
    raise exception 'Informe o nome completo.' using errcode = '22023';
  end if;
  if v_telefone !~ '^[0-9]{10,11}$' then
    raise exception 'Informe um telefone válido, com DDD.' using errcode = '22023';
  end if;

  update public.proprietarios
  set nome_completo = v_nome, telefone = v_telefone
  where user_id = (select auth.uid());
end;
$$;

-- Grava o nome do espaço. Os anúncios das quadras leem esse nome em
-- `proprietarios`, então a mudança aparece em todas as quadras do dono.
create or replace function public.salvar_nome_espaco(p_nome_espaco text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome_espaco, ''));
begin
  if not (select public.is_proprietario()) then
    raise exception 'Apenas proprietários podem alterar o espaço.' using errcode = '42501';
  end if;
  if char_length(v_nome) < 2 or char_length(v_nome) > 80 then
    raise exception 'Informe o nome do espaço.' using errcode = '22023';
  end if;

  update public.proprietarios
  set nome_espaco = v_nome
  where user_id = (select auth.uid());
end;
$$;

revoke all on function public.meu_perfil_proprietario() from public, anon, service_role;
revoke all on function public.salvar_perfil_proprietario(text, text) from public, anon, service_role;
revoke all on function public.salvar_nome_espaco(text) from public, anon, service_role;
grant execute on function public.meu_perfil_proprietario() to authenticated;
grant execute on function public.salvar_perfil_proprietario(text, text) to authenticated;
grant execute on function public.salvar_nome_espaco(text) to authenticated;

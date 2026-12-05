-- Convite da reserva (mudança "Convite com confirmação"): o link
-- /#/convite/<codigo> mostra a reserva, e o amigo confirma presença com nome e
-- telefone. O responsável vê quem confirmou em Minhas reservas. Depende de
-- 20261205220000_minhas_reservas.sql e 20261206010000_minhas_reservas_so_telefone.sql.
-- Documentação: docs/db/schema_bate_bola.md.

-- 1. O código passa a ser único no sistema todo (é o endereço do convite) ---------

-- Se por acaso dois telefones tiverem o mesmo código, o mais novo ganha outro.
update public.agendamentos a
   set codigo = public.gerar_codigo_reserva()
 where exists (
   select 1 from public.agendamentos b
   where b.codigo = a.codigo and b.created_at < a.created_at
 );

drop index if exists public.agendamentos_telefone_codigo_unico;
create unique index agendamentos_codigo_unico on public.agendamentos (codigo);

-- agendar_horario escolhe um código livre antes de gravar. Sem isso, uma
-- colisão de código cairia no "Este horário não está mais disponível".
create or replace function public.agendar_horario (
  p_quadra_id   uuid,
  p_data        date,
  p_hora_inicio smallint,
  p_nome        text,
  p_telefone    text
)
  returns table (
    agendamento_id uuid,
    quadra_nome    text,
    data           date,
    hora_inicio    smallint,
    hora_fim       smallint,
    codigo         text
  )
  language plpgsql
  security definer
  set search_path to ''
as $function$
#variable_conflict use_column
declare
  v_tel    text := regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g');
  v_id     uuid;
  v_codigo text;
begin
  if char_length(btrim(coalesce(p_nome, ''))) < 5 or btrim(coalesce(p_nome, '')) !~ '\s' then
    raise exception 'Informe o nome completo e o telefone.'
      using errcode = 'P0001', detail = 'DADOS_OBRIGATORIOS';
  end if;

  if char_length(v_tel) in (12, 13) and v_tel like '55%' then
    v_tel := substr(v_tel, 3);
  end if;

  if v_tel !~ '^[0-9]{10,11}$' then
    raise exception 'Informe um telefone válido, com DDD.'
      using errcode = 'P0001', detail = 'DADOS_OBRIGATORIOS';
  end if;

  loop
    v_codigo := public.gerar_codigo_reserva();
    exit when not exists (select 1 from public.agendamentos a where a.codigo = v_codigo);
  end loop;

  insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente, codigo)
  values (p_quadra_id, p_data, p_hora_inicio, btrim(p_nome), v_tel, v_codigo)
  returning public.agendamentos.id into v_id;

  return query
    select a.id, q.nome, a.data, a.hora_inicio, a.hora_fim, a.codigo
    from public.agendamentos a
    join public.quadras q on q.id = a.quadra_id
    where a.id = v_id;

exception
  when unique_violation then
    raise exception 'Este horário não está mais disponível.'
      using errcode = 'P0001', detail = 'HORARIO_OCUPADO';
end;
$function$;

revoke all on function public.agendar_horario(uuid, date, smallint, text, text) from public, service_role;
grant execute on function public.agendar_horario(uuid, date, smallint, text, text) to anon, authenticated;

-- 2. Tabela dos convidados ---------------------------------------------------------
-- Como o cliente (R5, R7), o convidado não tem conta: só nome e telefone.

create table public.convidados (
  id             uuid primary key default gen_random_uuid(),
  agendamento_id uuid not null references public.agendamentos (id) on delete cascade,
  nome           text not null check (char_length(btrim(nome)) between 2 and 120),
  telefone       text not null check (telefone ~ '^[0-9]{10,11}$'),
  created_at     timestamptz not null default now(),
  constraint convidados_telefone_unico unique (agendamento_id, telefone)
);

alter table public.convidados enable row level security;

-- O cliente só usa as funções abaixo. O proprietário lê os convidados das
-- reservas das próprias quadras.
create policy "convidados_proprietario_le" on public.convidados
  for select to authenticated
  using (exists (
    select 1 from public.agendamentos a
    where a.id = agendamento_id and public.e_dono_da_quadra(a.quadra_id)
  ));

revoke all on public.convidados from anon;
grant select on public.convidados to authenticated;

-- 3. Ver o convite (quem tem o link) ---------------------------------------------
-- Mostra só o primeiro nome do responsável e dos convidados: o link é
-- compartilhado em grupo e não deve expor nome completo nem telefone.

create or replace function public.primeiro_nome(p_nome text)
returns text
language sql
immutable
set search_path = ''
as $$ select split_part(btrim(coalesce(p_nome, '')), ' ', 1) $$;

create or replace function public.ver_convite(p_codigo text)
  returns table (
    codigo        text,
    quadra_nome   text,
    nome_espaco   text,
    data          date,
    hora_inicio   smallint,
    responsavel   text,
    convidados    text[],
    vagas         integer,
    encerrado     boolean
  )
  language sql
  stable
  security definer
  set search_path to ''
as $function$
  select a.codigo, q.nome, p.nome_espaco, a.data, a.hora_inicio,
         public.primeiro_nome(a.nome_cliente),
         coalesce(array(
           select public.primeiro_nome(c.nome)
           from public.convidados c
           where c.agendamento_id = a.id
           order by c.created_at
         ), '{}'),
         3 - (select count(*)::integer from public.convidados c where c.agendamento_id = a.id),
         (a.data + make_interval(hours => a.hora_inicio))
           <= (now() at time zone 'America/Sao_Paulo')
  from public.agendamentos a
  join public.quadras q on q.id = a.quadra_id
  left join public.proprietarios p on p.user_id = q.proprietario_id
  where a.codigo = upper(btrim(coalesce(p_codigo, '')));
$function$;

-- 4. Confirmar presença -------------------------------------------------------------
-- Até 3 convidados por reserva (com o responsável, 4 jogadores: uma partida de
-- duplas).

create or replace function public.entrar_no_convite(
  p_codigo   text,
  p_nome     text,
  p_telefone text
)
  returns void
  language plpgsql
  security definer
  set search_path to ''
as $function$
declare
  v_tel  text := regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g');
  v_nome text := btrim(coalesce(p_nome, ''));
  v_res  public.agendamentos%rowtype;
begin
  if char_length(v_tel) in (12, 13) and v_tel like '55%' then
    v_tel := substr(v_tel, 3);
  end if;

  if char_length(v_nome) < 2 or char_length(v_nome) > 120 or v_tel !~ '^[0-9]{10,11}$' then
    raise exception 'Informe seu nome e um telefone válido, com DDD.'
      using errcode = 'P0001', detail = 'DADOS_OBRIGATORIOS';
  end if;

  select * into v_res
  from public.agendamentos a
  where a.codigo = upper(btrim(coalesce(p_codigo, '')))
  for update;

  if not found then
    raise exception 'Convite não encontrado. Confira o link.'
      using errcode = 'P0001', detail = 'CONVITE_INVALIDO';
  end if;

  if (v_res.data + make_interval(hours => v_res.hora_inicio))
       <= (now() at time zone 'America/Sao_Paulo') then
    raise exception 'Este jogo já começou ou já passou.'
      using errcode = 'P0001', detail = 'CONVITE_ENCERRADO';
  end if;

  if v_res.telefone_cliente = v_tel
     or exists (select 1 from public.convidados c
                where c.agendamento_id = v_res.id and c.telefone = v_tel) then
    raise exception 'Este telefone já está confirmado neste jogo.'
      using errcode = 'P0001', detail = 'JA_CONFIRMADO';
  end if;

  if (select count(*) from public.convidados c where c.agendamento_id = v_res.id) >= 3 then
    raise exception 'O jogo já está completo.'
      using errcode = 'P0001', detail = 'CONVITE_LOTADO';
  end if;

  insert into public.convidados (agendamento_id, nome, telefone)
  values (v_res.id, v_nome, v_tel);
end;
$function$;

-- 5. Quem confirmou, para o responsável (Minhas reservas) ---------------------------
-- Mesmo filtro de consultar_reservas: reservas do telefone de hoje em diante.

create or replace function public.convidados_do_telefone(p_telefone text)
  returns table (agendamento_id uuid, nome text)
  language sql
  stable
  security definer
  set search_path to ''
as $function$
  with tel as (
    select case
      when char_length(d) in (12, 13) and d like '55%' then substr(d, 3)
      else d
    end as numero
    from (select regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g') as d) as x
  )
  select c.agendamento_id, c.nome
  from public.convidados c
  join public.agendamentos a on a.id = c.agendamento_id
  cross join tel
  where tel.numero ~ '^[0-9]{10,11}$'
    and a.telefone_cliente = tel.numero
    and a.data >= (now() at time zone 'America/Sao_Paulo')::date
  order by c.created_at;
$function$;

revoke all on function public.primeiro_nome(text) from public, anon, authenticated, service_role;
revoke all on function public.ver_convite(text) from public, service_role;
revoke all on function public.entrar_no_convite(text, text, text) from public, service_role;
revoke all on function public.convidados_do_telefone(text) from public, service_role;
grant execute on function public.ver_convite(text) to anon, authenticated;
grant execute on function public.entrar_no_convite(text, text, text) to anon, authenticated;
grant execute on function public.convidados_do_telefone(text) to anon, authenticated;

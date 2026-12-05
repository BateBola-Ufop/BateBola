-- Minhas reservas (mudança "Minhas reservas", T71 a T73): cada reserva ganha
-- um código de 6 caracteres. Com telefone + código, o cliente consulta a
-- reserva sem login, de qualquer aparelho. Documentação:
-- docs/db/schema_bate_bola.md.
--
-- Só telefone não basta: quem soubesse o telefone de alguém veria onde e
-- quando a pessoa vai jogar (R07, LGPD). O código é o segredo que só quem
-- reservou recebe. Na versão 2, ele também pode chegar por SMS.

-- 1. Gerador do código ---------------------------------------------------------
-- 31 símbolos sem os que se confundem (0/O, 1/I/L): 31^6 ≈ 887 milhões de
-- combinações. Os bytes vêm de gen_random_uuid(), que é aleatório seguro.

create or replace function public.gerar_codigo_reserva()
returns text
language sql
volatile
set search_path = ''
as $$
  select string_agg(
    substr('ABCDEFGHJKMNPQRSTUVWXYZ23456789', (get_byte(b, i) % 31) + 1, 1),
    '' order by i
  )
  from (select uuid_send(gen_random_uuid()) as b) as aleatorio,
       generate_series(0, 5) as i;
$$;

revoke all on function public.gerar_codigo_reserva() from public, anon, authenticated, service_role;

-- 2. Coluna ------------------------------------------------------------------

alter table public.agendamentos add column codigo text;

update public.agendamentos set codigo = public.gerar_codigo_reserva() where codigo is null;

alter table public.agendamentos
  alter column codigo set default public.gerar_codigo_reserva(),
  alter column codigo set not null,
  add constraint agendamentos_codigo_formato check (codigo ~ '^[A-Z0-9]{6}$');

create unique index agendamentos_telefone_codigo_unico
  on public.agendamentos (telefone_cliente, codigo);

-- 3. agendar_horario devolve o código -----------------------------------------
-- O tipo de retorno muda, então a função é recriada.

drop function public.agendar_horario(uuid, date, smallint, text, text);

create function public.agendar_horario (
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
  v_tel text := regexp_replace(coalesce(p_telefone, ''), '\D', '', 'g');
  v_id  uuid;
begin
  if char_length(btrim(coalesce(p_nome, ''))) < 5 or btrim(coalesce(p_nome, '')) !~ '\s' then
    raise exception 'Informe o nome completo e o telefone.'
      using errcode = 'P0001', detail = 'DADOS_OBRIGATORIOS';
  end if;

  -- Aceita "+55 31 99999-0000": remove o código do país para que o mesmo
  -- telefone sempre vire a mesma chave (senão o limite diário seria burlado).
  if char_length(v_tel) in (12, 13) and v_tel like '55%' then
    v_tel := substr(v_tel, 3);
  end if;

  if v_tel !~ '^[0-9]{10,11}$' then
    raise exception 'Informe um telefone válido, com DDD.'
      using errcode = 'P0001', detail = 'DADOS_OBRIGATORIOS';
  end if;

  insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente)
  values (p_quadra_id, p_data, p_hora_inicio, btrim(p_nome), v_tel)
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

-- 4. Consulta pelo cliente ------------------------------------------------------
-- Devolve só a reserva daquele telefone com aquele código (nada de listar as
-- outras reservas do telefone).

create or replace function public.consultar_reserva (
  p_telefone text,
  p_codigo   text
)
  returns table (
    agendamento_id uuid,
    codigo         text,
    quadra_id      uuid,
    quadra_nome    text,
    nome_espaco    text,
    data           date,
    hora_inicio    smallint,
    nome_cliente   text,
    telefone       text
  )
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
  select a.id, a.codigo, q.id, q.nome, p.nome_espaco, a.data, a.hora_inicio,
         a.nome_cliente, a.telefone_cliente
  from public.agendamentos a
  join public.quadras q on q.id = a.quadra_id
  left join public.proprietarios p on p.user_id = q.proprietario_id
  cross join tel
  where a.telefone_cliente = tel.numero
    and a.codigo = upper(btrim(coalesce(p_codigo, '')));
$function$;

revoke all on function public.consultar_reserva(text, text) from public, service_role;
grant execute on function public.consultar_reserva(text, text) to anon, authenticated;

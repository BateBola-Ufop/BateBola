-- Minhas reservas só pelo telefone (revisão da mudança #121, decisão da PM em
-- 06/12): o cliente informa o telefone e vê as próprias reservas de hoje em
-- diante. Depende de 20261205220000_minhas_reservas.sql (coluna `codigo`).
-- Documentação: docs/db/schema_bate_bola.md.
--
-- O código da reserva continua existindo, mas deixa de ser exigido na
-- consulta: ele passa a identificar o link de convite da reserva.
--
-- Risco aceito (R07, LGPD): quem souber o telefone de alguém vê onde e quando
-- a pessoa vai jogar. Para reduzir, a consulta não mostra reservas passadas.

-- 1. Sai a consulta por telefone + código ---------------------------------------

drop function if exists public.consultar_reserva(text, text);

-- 2. Consulta pelo telefone ---------------------------------------------------------
-- Reservas do telefone de hoje (horário de Brasília) em diante, em ordem.

create or replace function public.consultar_reservas (p_telefone text)
  returns table (
    agendamento_id uuid,
    codigo         text,
    quadra_id      uuid,
    quadra_nome    text,
    nome_espaco    text,
    data           date,
    hora_inicio    smallint,
    nome_cliente   text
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
  select a.id, a.codigo, q.id, q.nome, p.nome_espaco, a.data, a.hora_inicio, a.nome_cliente
  from public.agendamentos a
  join public.quadras q on q.id = a.quadra_id
  left join public.proprietarios p on p.user_id = q.proprietario_id
  cross join tel
  where tel.numero ~ '^[0-9]{10,11}$'
    and a.telefone_cliente = tel.numero
    and a.data >= (now() at time zone 'America/Sao_Paulo')::date
  order by a.data, a.hora_inicio;
$function$;

revoke all on function public.consultar_reservas(text) from public, service_role;
grant execute on function public.consultar_reservas(text) to anon, authenticated;

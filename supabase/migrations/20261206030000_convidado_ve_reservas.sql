-- O convidado também vê os jogos em Minhas reservas (mudança #73): com o
-- telefone que usou para confirmar presença, ele encontra os jogos para os
-- quais foi convidado, de hoje em diante. Depende de
-- 20261206020000_convite_reserva.sql. Documentação: docs/db/schema_bate_bola.md.
--
-- Mostra o que o próprio link do convite já mostra (quadra, horário e o
-- primeiro nome de quem reservou), mais o código, para abrir o convite.

create or replace function public.reservas_como_convidado(p_telefone text)
  returns table (
    agendamento_id uuid,
    codigo         text,
    quadra_id      uuid,
    quadra_nome    text,
    nome_espaco    text,
    data           date,
    hora_inicio    smallint,
    responsavel    text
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
         public.primeiro_nome(a.nome_cliente)
  from public.convidados c
  join public.agendamentos a on a.id = c.agendamento_id
  join public.quadras q on q.id = a.quadra_id
  left join public.proprietarios p on p.user_id = q.proprietario_id
  cross join tel
  where tel.numero ~ '^[0-9]{10,11}$'
    and c.telefone = tel.numero
    and a.data >= (now() at time zone 'America/Sao_Paulo')::date
  order by a.data, a.hora_inicio;
$function$;

revoke all on function public.reservas_como_convidado(text) from public, service_role;
grant execute on function public.reservas_como_convidado(text) to anon, authenticated;

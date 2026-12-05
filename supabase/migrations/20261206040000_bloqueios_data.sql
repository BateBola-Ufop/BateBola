-- Bloqueio de quadras por data inteira. Reservas existentes são preservadas;
-- novas reservas são recusadas no trigger, mesmo que a chamada ignore o app.
-- Documentação: docs/db/schema_bate_bola.md.

create table public.bloqueios_quadras (
  quadra_id uuid not null references public.quadras (id) on delete cascade,
  data date not null,
  created_at timestamptz not null default now(),
  constraint bloqueios_quadras_pkey primary key (quadra_id, data)
);

alter table public.bloqueios_quadras enable row level security;

create policy "bloqueios_quadras_proprietario_le"
  on public.bloqueios_quadras
  for select
  to authenticated
  using ((select public.e_dono_da_quadra(quadra_id)));

create policy "bloqueios_quadras_proprietario_insere"
  on public.bloqueios_quadras
  for insert
  to authenticated
  with check ((select public.e_dono_da_quadra(quadra_id)));

create policy "bloqueios_quadras_proprietario_apaga"
  on public.bloqueios_quadras
  for delete
  to authenticated
  using ((select public.e_dono_da_quadra(quadra_id)));

revoke all on public.bloqueios_quadras from public, anon, authenticated;
grant select, insert, delete on public.bloqueios_quadras to authenticated;

-- Uma leitura pública limitada aos IDs que já aparecem na lista pública.
create or replace function public.quadras_bloqueadas_na_data(p_data date)
returns table (quadra_id uuid)
language sql
stable
security definer
set search_path to ''
as $function$
  select b.quadra_id
  from public.bloqueios_quadras b
  join public.quadras q on q.id = b.quadra_id
  where b.data = p_data
    and q.ativa
    and q.excluida_em is null;
$function$;

revoke all on function public.quadras_bloqueadas_na_data(date)
  from public, service_role;
grant execute on function public.quadras_bloqueadas_na_data(date)
  to anon, authenticated;

-- O mesmo lock é obtido pelo trigger de reserva: uma reserva concorrente não
-- consegue passar pela validação enquanto um bloqueio do mesmo dia é criado.
create or replace function public.serializar_bloqueio_data()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  perform pg_advisory_xact_lock(
    hashtextextended(new.quadra_id::text || ':' || new.data::text, 0)
  );
  return new;
end;
$function$;

revoke all on function public.serializar_bloqueio_data()
  from public, anon, authenticated, service_role;

create trigger bloqueios_quadras_serializar
  before insert on public.bloqueios_quadras
  for each row
  execute function public.serializar_bloqueio_data();

create or replace function public.horarios_disponiveis (
  p_quadra_id uuid,
  p_data      date
)
  returns table (
    hora_inicio smallint,
    hora_fim    smallint
  )
  language sql
  stable
  security definer
  set search_path to ''
  as $function$
  select h::smallint, (h + 1)::smallint
  from public.quadras q
  join public.disponibilidades d
    on d.quadra_id = q.id
   and d.dia_semana = extract(dow from p_data)::smallint
  cross join lateral generate_series(d.hora_inicio, d.hora_fim - 1) as h
  where q.id = p_quadra_id
    and q.ativa
    and q.excluida_em is null
    and not exists (
      select 1 from public.bloqueios_quadras b
      where b.quadra_id = q.id and b.data = p_data
    )
    and not exists (
      select 1 from public.agendamentos a
      where a.quadra_id = q.id and a.data = p_data and a.hora_inicio = h
    )
    and (p_data + make_time(h, 0, 0)) > (now() at time zone 'America/Sao_Paulo')
  order by h;
$function$;

revoke all on function public.horarios_disponiveis(uuid, date)
  from public, service_role;
grant execute on function public.horarios_disponiveis(uuid, date)
  to anon, authenticated;

create or replace function public.validar_agendamento()
  returns trigger
  language plpgsql
  security definer
  set search_path to ''
  as $function$
declare
  v_agora timestamp := (now() at time zone 'America/Sao_Paulo');
  v_total integer;
begin
  perform pg_advisory_xact_lock(
    hashtextextended(new.telefone_cliente || ':' || new.data::text, 0)
  );

  perform pg_advisory_xact_lock(
    hashtextextended(new.quadra_id::text || ':' || new.data::text, 0)
  );

  if not exists (
    select 1 from public.quadras q
    where q.id = new.quadra_id and q.ativa and q.excluida_em is null
  ) then
    raise exception 'Esta quadra não está disponível para agendamento.'
      using errcode = 'P0001', detail = 'QUADRA_INDISPONIVEL';
  end if;

  if exists (
    select 1 from public.bloqueios_quadras b
    where b.quadra_id = new.quadra_id and b.data = new.data
  ) then
    raise exception 'Esta quadra está bloqueada para novas reservas nesta data.'
      using errcode = 'P0001', detail = 'QUADRA_BLOQUEADA_DATA';
  end if;

  if not exists (
    select 1 from public.disponibilidades d
    where d.quadra_id = new.quadra_id
      and d.dia_semana = extract(dow from new.data)::smallint
      and new.hora_inicio >= d.hora_inicio
      and new.hora_inicio + 1 <= d.hora_fim
  ) then
    raise exception 'Este horário está fora do período de funcionamento da quadra.'
      using errcode = 'P0001', detail = 'FORA_DA_DISPONIBILIDADE';
  end if;

  if (new.data + make_time(new.hora_inicio::int, 0, 0)) <= v_agora then
    raise exception 'Não é possível agendar um horário que já passou.'
      using errcode = 'P0001', detail = 'HORARIO_PASSADO';
  end if;

  if new.data > (v_agora::date + 30) then
    raise exception 'Só é possível agendar com até 30 dias de antecedência.'
      using errcode = 'P0001', detail = 'HORIZONTE_EXCEDIDO';
  end if;

  select count(*) into v_total
  from public.agendamentos a
  where a.telefone_cliente = new.telefone_cliente
    and a.data = new.data;

  if v_total >= 2 then
    raise exception 'O limite é de 2 horários por dia para o mesmo telefone.'
      using errcode = 'P0001', detail = 'LIMITE_DIARIO';
  end if;

  return new;
end;
$function$;

revoke all on function public.validar_agendamento()
  from public, anon, authenticated, service_role;

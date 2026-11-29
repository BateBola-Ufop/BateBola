-- Documentação deste seed: docs/db/seed-v1.md

insert into public.quadras (id, nome, descricao) values
  ('11111111-1111-1111-1111-111111111111', 'Quadra 1', 'Saibro, coberta'),
  ('22222222-2222-2222-2222-222222222222', 'Quadra 3', 'Rápida, descoberta');

insert into public.disponibilidades (quadra_id, dia_semana, hora_inicio, hora_fim)
select q.id, d, 8, 18
from public.quadras q, generate_series(1, 5) as d;

insert into public.disponibilidades (quadra_id, dia_semana, hora_inicio, hora_fim)
values ('11111111-1111-1111-1111-111111111111', 6, 8, 12);

insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente) values
  ('11111111-1111-1111-1111-111111111111', date_trunc('week', current_date)::date + 7, 9,
     'Maria Souza Lima',   '31999990001'),
  ('11111111-1111-1111-1111-111111111111', date_trunc('week', current_date)::date + 7, 10,
     'João Pereira Alves', '31999990002');

insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente) values
  ('11111111-1111-1111-1111-111111111111', date_trunc('week', current_date)::date + 8, 10,
     'Carlos Eduardo Dias', '31999990000'),
  ('11111111-1111-1111-1111-111111111111', date_trunc('week', current_date)::date + 8, 11,
     'Carlos Eduardo Dias', '31999990000');

insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente) values
  ('22222222-2222-2222-2222-222222222222', date_trunc('week', current_date)::date + 9, 14,
     'Ana Clara Rocha', '31999990003');

insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente) values
  ('11111111-1111-1111-1111-111111111111', date_trunc('week', current_date)::date + 12, 9,
     'Beatriz Nogueira Costa', '31999990004');

insert into public.agendamentos (quadra_id, data, hora_inicio, nome_cliente, telefone_cliente) values
  ('22222222-2222-2222-2222-222222222222', date_trunc('week', current_date)::date + 21, 15,
     'Eduardo Martins Prado', '31999990005');
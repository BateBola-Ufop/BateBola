-- Mantém a data da última alteração do perfil do proprietário.
-- Depende de public.set_updated_at(), criada pelo schema inicial.

alter table public.proprietarios
  add column if not exists updated_at timestamptz not null default now();

drop trigger if exists proprietarios_set_updated_at on public.proprietarios;
create trigger proprietarios_set_updated_at
  before update on public.proprietarios
  for each row execute function public.set_updated_at();

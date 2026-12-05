-- Migration: endereço das quadras (schema v1)
-- Cria com: supabase migration new endereco_quadras  (e cole este conteúdo)
--
-- Só altera a estrutura: todas as colunas são opcionais (aceitam NULL), então as
-- linhas que já existem em quadras continuam válidas e ficam com o endereço vazio.
-- Dados de teste do endereço vão no seed.sql, não aqui.

alter table public.quadras
  add column rua         text,
  add column numero      text,
  add column complemento text,
  add column bairro      text,
  add column cidade      text,
  add column uf          text,
  add column cep         text;

-- As verificações aceitam NULL (campo não informado), mas recusam texto vazio.
alter table public.quadras
  add constraint quadras_rua_check         check (char_length(btrim(rua))         between 1 and 120),
  add constraint quadras_numero_check      check (char_length(btrim(numero))      between 1 and 20),
  add constraint quadras_complemento_check check (char_length(btrim(complemento)) between 1 and 60),
  add constraint quadras_bairro_check      check (char_length(btrim(bairro))      between 1 and 80),
  add constraint quadras_cidade_check      check (char_length(btrim(cidade))      between 1 and 80),
  add constraint quadras_uf_check          check (uf ~ '^[A-Z]{2}$'),
  add constraint quadras_cep_check         check (cep ~ '^[0-9]{8}$');

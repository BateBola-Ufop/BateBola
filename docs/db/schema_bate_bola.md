# Schema do banco de dados: versão 1

Sistema de Agendamento de Quadras de Tênis · Supabase (PostgreSQL + Auth)

Base: Documento de Visão v1.2 (RF01 a RF11, HU01 a HU10, RNF06 a RNF08, R5 a R7).

Nesta versão o cliente não tem conta nem tabela própria (R5): o **nome e o telefone ficam dentro de `agendamentos`**, e o telefone (só dígitos, com DDD) é a identidade do cliente (P4).

![Diagrama entidade-relacionamento](bate-bola-schema.png)

O diagrama mostra o modelo de dados base. As mudanças posteriores descritas nesta página — como proprietário, foto, reservas, convidados, bloqueios e endereço — também devem ser conferidas nas seções abaixo e nas migrations correspondentes.

## 1. Antes de aplicar

1. Em **Authentication > Sign In / Providers**, deixe **Allow new users to sign up** **ligado**: o proprietário cria a própria conta pelo site (P7 revisada, mudança #112). Com essa opção desligada, o cadastro mostra "O cadastro de novos proprietários está desativado no momento". A versão anterior desta instrução mandava desligar, porque a conta era criada pela equipe.
2. **Não** desative o provedor de e-mail: o proprietário entra com e-mail e senha.
3. O schema deve ficar como migration versionada em `supabase/migrations/<timestamp>_schema_inicial.sql`.
4. Se o projeto já tem estas tabelas (por exemplo, veio de `supabase db pull`), **não rode o arquivo `schema_quadras_tenis.sql` de novo**. Nunca edite uma migration já aplicada: mudanças de schema entram em migrations novas.

## 2. Tabelas

### 2.1 `proprietarios` (RF07)

Usuários do Supabase Auth que têm acesso à área restrita. O e-mail fica em `auth.users` e não é duplicado aqui.

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `user_id` | uuid | Chave primária e FK para `auth.users` (`on delete cascade`) |
| `nome_espaco` | text | Nome do espaço, 2 a 80 caracteres; aparece para o cliente no cartão da quadra (RF12) |
| `nome_completo` | text | Dados pessoais do proprietário, alteráveis pelas RPCs autenticadas |
| `telefone` | text | Telefone para localizar reservas; 10 ou 11 dígitos |
| `created_at`, `updated_at` | timestamptz | `updated_at` é atualizado automaticamente quando o perfil muda |

A linha é criada pelo gatilho `proprietarios_criar_no_cadastro` quando a conta é criada pelo site com os metadados `tipo = proprietario` (RF12, migração `20261205200000_proprietario_cadastro.sql`).

O nome completo e o telefone são atualizados por `salvar_perfil_proprietario`; o nome do espaço é atualizado por `salvar_nome_espaco`. O trigger `proprietarios_set_updated_at` mantém `updated_at`.

### 2.2 `quadras` (RF01, RF08, RF09)

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `id` | uuid | Chave primária |
| `nome` | text | 1 a 80 caracteres |
| `descricao` | text | Até 500 caracteres |
| `ativa` | boolean | Disponível ou indisponível para agendamento (RF09) |
| `proprietario_id` | uuid | Dono da quadra, FK para `proprietarios`; padrão `auth.uid()` (RF12) |
| `excluida_em` | timestamptz | Remoção lógica (RF08): preserva o histórico dos relatórios |
| `foto_url` | text | Endereço público da foto no Storage; `null` usa a foto padrão do app |
| `rua` | text | Opcional; de 1 a 120 caracteres quando preenchida |
| `numero` | text | Opcional; de 1 a 20 caracteres quando preenchido |
| `complemento` | text | Opcional; de 1 a 60 caracteres quando preenchido |
| `bairro` | text | Opcional; de 1 a 80 caracteres quando preenchido |
| `cidade` | text | Opcional; de 1 a 80 caracteres quando preenchida |
| `uf` | text | Opcional; sigla em duas letras maiúsculas |
| `cep` | text | Opcional; oito dígitos, sem hífen |
| `created_at`, `updated_at` | timestamptz | `updated_at` é mantido por trigger |

O nome da quadra é único entre as quadras não removidas **do mesmo proprietário**, sem diferenciar maiúsculas de minúsculas (índice `quadras_nome_unico`).

**Foto da quadra** (migration `20261205210000_quadras_foto.sql`): o arquivo vai para o bucket público `quadras` do Storage, em `<id da quadra>/<data>.<jpg|png|webp>`, com até 5 MB. Qualquer pessoa vê a foto pelo link; só o dono da quadra envia, troca ou apaga (`e_dono_da_foto()`, que usa `e_dono_da_quadra()`). Ao remover a foto no app, `foto_url` volta a `null` (o arquivo antigo continua no bucket).

**Endereço da quadra** (migration `20261206050000_enderecos_quadras.sql`): adiciona as colunas opcionais `rua`, `numero`, `complemento`, `bairro`, `cidade`, `uf` e `cep`; elas aceitam `NULL` e não alteram as linhas existentes. `rua`, `numero`, `complemento`, `bairro` e `cidade` recusam texto vazio e têm limites de comprimento; `uf` deve conter duas letras maiúsculas e `cep`, oito dígitos sem pontuação. Os valores de teste devem ser adicionados ao seed, não à migration.

### 2.3 `disponibilidades` (RF09, CT07)

Janelas semanais de horas cheias em que cada quadra pode ser agendada.

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `id` | uuid | Chave primária |
| `quadra_id` | uuid | FK para `quadras` (`on delete cascade`) |
| `dia_semana` | smallint | 0 = domingo até 6 = sábado |
| `hora_inicio` | smallint | 0 a 23 |
| `hora_fim` | smallint | 1 a 24, **exclusiva** |
| `created_at` | timestamptz | |

A janela de 8 a 12 libera os horários 8, 9, 10 e 11. A restrição `hora_fim > hora_inicio` e uma restrição de exclusão (`disponibilidades_sem_sobreposicao`) impedem janelas sobrepostas na mesma quadra e no mesmo dia.

Exemplo: segunda a sexta, das 8h às 18h, são cinco linhas (`dia_semana` de 1 a 5, `hora_inicio` 8, `hora_fim` 18).

### 2.4 `agendamentos` (RF03 a RF06, RF10, RF11)

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `id` | uuid | Chave primária |
| `quadra_id` | uuid | FK para `quadras` (`on delete restrict`) |
| `data` | date | |
| `hora_inicio` | smallint | 0 a 23 |
| `hora_fim` | smallint | Gerada: `hora_inicio + 1` |
| `nome_cliente` | text | 5 a 120 caracteres e ao menos um espaço (nome completo, RF03) |
| `telefone_cliente` | text | Só dígitos, 10 ou 11 (DDD + número) |
| `codigo` | text | Código da reserva, 6 caracteres de `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (sem 0/O e 1/I/L). Gerado pelo banco (`gerar_codigo_reserva()`); único por telefone. Único no sistema todo (`agendamentos_codigo_unico`): é o endereço do convite (`/convite/<codigo>`, mudança #73). Não é pedido na consulta das reservas (só o telefone) |
| `created_at` | timestamptz | |

A duração é fixa em 1 hora (P5, R6), por isso só existe `hora_inicio`.

A restrição única `agendamentos_quadra_horario_unico` sobre `(quadra_id, data, hora_inicio)` impede dois agendamentos no mesmo horário da mesma quadra, mesmo com acessos simultâneos (RF05, RNF08, CT05, risco R01).

Índices: `(data, quadra_id)` para os filtros do proprietário e `(telefone_cliente, data)` para o limite diário.

### 2.5 `convidados` (RF14, mudança #73)

Amigos que confirmaram presença pelo link do convite. Como o cliente, não têm conta (R5, R7).

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `id` | uuid | Chave primária |
| `agendamento_id` | uuid | FK para `agendamentos` (`on delete cascade`) |
| `nome` | text | 2 a 120 caracteres |
| `telefone` | text | Só dígitos, 10 ou 11 |
| `created_at` | timestamptz | |

A restrição `convidados_telefone_unico` sobre `(agendamento_id, telefone)` impede o mesmo telefone duas vezes no mesmo jogo.

### 2.6 `bloqueios_quadras` (RF09)

Exceções de funcionamento para um dia inteiro, gerenciadas pelo proprietário.

| Coluna | Tipo | Observação |
| --- | --- | --- |
| `quadra_id` | uuid | FK para `quadras` (`on delete cascade`) |
| `data` | date | Dia sem novas reservas |
| `created_at` | timestamptz | |

A chave primária `(quadra_id, data)` impede bloqueios duplicados. O bloqueio não cancela nem altera as reservas existentes.

## 3. Regras de negócio no banco

As regras valem para qualquer caminho de escrita, porque ficam no trigger `agendamentos_validar` (função `validar_agendamento`), e não só no app. Na ordem em que são verificadas:

1. Bloqueio por telefone e data (`pg_advisory_xact_lock`), para que dois pedidos simultâneos não passem juntos do limite de 2 (RF04).
2. A quadra precisa estar ativa e não removida.
3. Bloqueio por quadra e data (`pg_advisory_xact_lock`): se o proprietário bloquear o dia em paralelo a uma reserva, uma das operações aguarda a outra.
4. A quadra não pode estar bloqueada na data. O bloqueio impede novas reservas e não cancela as existentes.
5. O horário precisa estar dentro de uma janela de `disponibilidades` da quadra, no dia da semana da data.
6. O horário não pode já ter passado (fuso America/Sao_Paulo).
7. A data não pode passar de 30 dias à frente. Esse horizonte impede que um script anônimo lote a agenda de meses. O número está no trigger e pode ser ajustado.
8. No máximo 2 horários por dia para o mesmo telefone (RF04, CT04).

Quando uma regra é violada, o erro é do tipo `P0001`, com a mensagem em português e o **código da regra em `details`** (`PostgrestException.details` no Flutter):

| Código em `details` | Mensagem | Quem gera |
| --- | --- | --- |
| `DADOS_OBRIGATORIOS` | Informe o nome completo e o telefone. / Informe um telefone válido, com DDD. | `agendar_horario` |
| `QUADRA_INDISPONIVEL` | Esta quadra não está disponível para agendamento. | trigger |
| `QUADRA_BLOQUEADA_DATA` | Esta quadra está bloqueada para novas reservas nesta data. | trigger |
| `FORA_DA_DISPONIBILIDADE` | Este horário está fora do período de funcionamento da quadra. | trigger |
| `HORARIO_PASSADO` | Não é possível agendar um horário que já passou. | trigger |
| `HORIZONTE_EXCEDIDO` | Só é possível agendar com até 30 dias de antecedência. | trigger |
| `LIMITE_DIARIO` | O limite é de 2 horários por dia para o mesmo telefone. | trigger |
| `HORARIO_OCUPADO` | Este horário não está mais disponível. | `agendar_horario`, ao violar a restrição única |

## 4. Funções expostas ao cliente (sem login)

O cliente nunca lê a tabela `agendamentos` (RNF07): para reservas, usa as funções abaixo, que rodam com `security definer`. A filtragem pública de bloqueios só retorna IDs de quadras já visíveis.

### `horarios_disponiveis(p_quadra_id uuid, p_data date)` (RF02, CT01)

Devolve `hora_inicio` e `hora_fim` dos horários livres da quadra na data. Considera só quadras ativas, usa as janelas de `disponibilidades` do dia da semana, exclui horários já agendados e datas bloqueadas e, para a data de hoje, exclui horas que já passaram.

### `quadras_bloqueadas_na_data(p_data date)`

Retorna os IDs das quadras ativas e não removidas bloqueadas na data. É uma função pública limitada à filtragem das quadras já visíveis ao cliente; o acesso à tabela de bloqueios continua restrito ao proprietário.

### `agendar_horario(p_quadra_id uuid, p_data date, p_hora_inicio smallint, p_nome text, p_telefone text)` (RF03, RF06, CT02 a CT05)

Valida os dados, cria o agendamento e devolve a confirmação: `agendamento_id`, `quadra_nome`, `data`, `hora_inicio`, `hora_fim` e `codigo` (o código da reserva, mudança #121).

O telefone é normalizado antes de gravar: ficam só os dígitos e, se sobrarem 12 ou 13 dígitos começando por `55`, o código do país é removido. Assim `+55 31 99999-0000` e `(31) 99999-0000` viram a mesma chave, e o limite diário não pode ser burlado trocando a forma de digitar.

### `consultar_reservas(p_telefone text)` (RF13, CT11)

Reservas do cliente no "Meu perfil" (mudança #121): devolve as reservas do telefone **de hoje em diante** (data de Brasília), em ordem de data e hora. Normaliza o telefone como `agendar_horario`; telefone inválido não devolve nada. Devolve `agendamento_id`, `codigo`, `quadra_id`, `quadra_nome`, `nome_espaco`, `data`, `hora_inicio` e `nome_cliente`.

Risco aceito pela PM em 06/12 (R07, LGPD): quem souber o telefone de alguém vê onde e quando a pessoa vai jogar. Para reduzir, a consulta não traz reservas passadas. A primeira versão pedia telefone + código (`consultar_reserva`, migração `20261205220000_minhas_reservas.sql`); ela foi trocada por esta em `20261206010000_minhas_reservas_so_telefone.sql`.

### `ver_convite(p_codigo text)` (RF14, CT12)

O que o link do convite mostra: `codigo`, `quadra_nome`, `nome_espaco`, `data`, `hora_inicio`, `responsavel`, `convidados` (lista), `vagas` e `encerrado` (o jogo já começou). Os nomes saem só com o primeiro nome, porque o link circula em grupos.

### `entrar_no_convite(p_codigo text, p_nome text, p_telefone text)` (RF14, CT12)

Confirma presença. Recusa, pelo `details` do erro: `DADOS_OBRIGATORIOS` (nome com menos de 2 caracteres ou telefone inválido), `CONVITE_INVALIDO` (código não existe), `CONVITE_ENCERRADO` (o jogo já começou), `JA_CONFIRMADO` (telefone de quem reservou ou já confirmado) e `CONVITE_LOTADO` (já tem 3 amigos; com quem reservou, 4 jogadores).

### `convidados_do_telefone(p_telefone text)` (RF14)

Para o "Meu perfil": nome completo de quem confirmou em cada reserva do telefone, de hoje em diante (o mesmo filtro de `consultar_reservas`).

### `reservas_como_convidado(p_telefone text)` (RF14, CT13)

Para o "Meu perfil", do lado do convidado: os jogos de hoje em diante em que o telefone confirmou presença. Devolve `agendamento_id`, `codigo` (para abrir o convite), `quadra_id`, `quadra_nome`, `nome_espaco`, `data`, `hora_inicio` e `responsavel` (só o primeiro nome de quem reservou, como no link do convite).

### Funções auxiliares

- `is_proprietario()`: devolve se o usuário logado está em `proprietarios`. É usada pelas policies.
- `e_dono_da_quadra(quadra_id)`: devolve se a quadra é do proprietário logado. Filtra `disponibilidades` e `agendamentos` por dono.
- `criar_proprietario_no_cadastro()`: gatilho em `auth.users` que cria a linha em `proprietarios` no cadastro pelo site.
- `meu_perfil_proprietario()`, `salvar_perfil_proprietario(nome, telefone)` e `salvar_nome_espaco(nome)`: consultam e atualizam os dados do proprietário autenticado.
- `set_updated_at()`: trigger que atualiza `quadras.updated_at`.
- `primeiro_nome(nome)`: primeiro nome, usado por `ver_convite`. Sem permissão de execução pela API.
- `gerar_codigo_reserva()`: gera o código da reserva com bytes aleatórios de `gen_random_uuid()`. Sem permissão de execução pela API.

## 5. Permissões e RLS (RNF06, RNF07)

Projetos novos do Supabase não expõem tabelas do schema `public` à Data API automaticamente, então o schema faz **GRANTs explícitos**. O RLS continua filtrando as linhas.

| Papel | `quadras` | `disponibilidades` | `agendamentos` | `bloqueios_quadras` | `proprietarios` | `convidados` |
| --- | --- | --- | --- | --- | --- | --- |
| Anônimo | Lê só as ativas e não removidas | Nada | Nada | Nada; consulta apenas os IDs pela função `quadras_bloqueadas_na_data` | Lê `user_id` e `nome_espaco` | Nada; usa as funções do convite |
| Proprietário | Tudo nas **próprias** quadras; lê as ativas dos outros como o público | Tudo nas próprias quadras | Lê e apaga os das próprias quadras | Lê, insere e apaga os bloqueios das próprias quadras | Lê `user_id` e `nome_espaco` | Lê os das próprias quadras |

No Storage, o bucket `quadras` é público para leitura; enviar, trocar e apagar a foto exige ser o dono da quadra.

- Ninguém insere em `agendamentos` pela API direta: o cliente usa `agendar_horario()`.
- `convidados`: o anônimo não lê nem grava pela API (usa `ver_convite()` e `entrar_no_convite()`); o proprietário lê os convidados das reservas das próprias quadras.
- `proprietarios` só expõe `user_id` e `nome_espaco`; ninguém grava nela pela API, só o gatilho do cadastro.
- O proprietário pode apagar um agendamento (erro, desistência ou agendamento indevido), e isso libera o horário.

## 6. Implantação

O proprietário se cadastra pelo site (`/proprietario/cadastro`, P7 revisada). Para funcionar no Supabase:

1. Rodar a migração `supabase/migrations/20261205200000_proprietario_cadastro.sql` (SQL Editor ou `supabase db push`).
2. Em **Authentication > Sign In / Providers**, deixar **Allow new users to sign up** ligado.
3. Para as fotos, rodar `supabase/migrations/20261205210000_quadras_foto.sql`.
4. Para as reservas do cliente (mudança #121), rodar `supabase/migrations/20261205220000_minhas_reservas.sql`, que acrescenta o código da reserva.
5. Para adicionar endereço às quadras, rodar `supabase/migrations/20261206050000_enderecos_quadras.sql`. As colunas são opcionais e preservam os registros existentes.
6. Para as reservas do cliente, rodar `supabase/migrations/20261206010000_minhas_reservas_so_telefone.sql`, que troca a consulta para só o telefone.
7. Para o convite (mudança #73), rodar `supabase/migrations/20261206020000_convite_reserva.sql`.
8. A migration `20261206030000_convidado_ve_reservas.sql` cria `reservas_como_convidado(p_telefone)`, para o convidado encontrar no "Meu perfil" os jogos em que confirmou presença. Ela depende da migration do convite.
9. A migration `20261206040000_bloqueios_data.sql` cria os bloqueios por data e atualiza a consulta e a validação de horários. (Ela tinha a versão `20261206030000`, repetida com `convidado_ve_reservas`; ganhou uma versão própria porque o Supabase exige versões únicas.)
10. Para o perfil do proprietário, rode `20261206060000_perfil_proprietario.sql` e depois `20261206232400_proprietarios_updated_at.sql`. A primeira cria as RPCs de leitura e gravação; a segunda adiciona `updated_at` e o trigger que o atualiza.
11. Se **Confirm email** estiver ligado, o **Site URL** precisa ser `https://batebola-ufop.github.io/BateBola/` e as **Redirect URLs** precisam incluir `https://batebola-ufop.github.io/BateBola/**`; senão o link do e-mail leva para `localhost`.

Uma conta criada à mão em **Authentication > Users** continua podendo virar proprietária:

```sql
insert into public.proprietarios (user_id, nome_espaco)
select id, 'Nome do espaço' from auth.users where email = 'email@exemplo.com'
on conflict (user_id) do nothing;
```

## 7. Comportamentos decididos

Para constar no relatório:

- Desativar ou remover uma quadra, ou reduzir sua disponibilidade, **não cancela** agendamentos já feitos. A tela do proprietário deve avisar dos agendamentos futuros.
- Bloquear uma data inteira **não cancela** reservas já feitas. A quadra deixa de aparecer para novas reservas nessa data, e o banco recusa qualquer nova tentativa.
- O proprietário enxerga quadras com `excluida_em` preenchido. O app deve filtrar `excluida_em is null` nas listas do dia a dia.
- O telefone não é verificado (P4): qualquer pessoa pode usar o número de outra e consumir a cota diária dela. É uma limitação aceita no protótipo.
- LGPD (R7, RNF07): o banco só restringe o acesso. Faltam, no app, o aviso de consentimento no formulário e uma política de retenção, por exemplo:

```sql
delete from public.agendamentos where data < current_date - interval '12 months';
```

## 8. Exemplo de relatório de locações (RF11, CT08)

O RLS restringe a consulta ao proprietário. Troque o período conforme o relatório.

```sql
select q.nome as quadra, a.data, a.hora_inicio, a.hora_fim,
       a.nome_cliente, a.telefone_cliente
from public.agendamentos a
join public.quadras q on q.id = a.quadra_id
where a.data between '2026-11-01' and '2026-11-30'
order by a.data, a.hora_inicio, q.nome;
```

## 9. Requisitos e onde são atendidos

| Requisito | Onde no schema |
| --- | --- |
| RF01 Consultar quadras | `quadras` com a policy pública (só ativas) |
| RF02 Consultar horários | `horarios_disponiveis()` |
| RF03 Agendar horário | `agendar_horario()` e `agendamentos` |
| RF04 Limite de 2 por dia | Trigger `agendamentos_validar` |
| RF05 Evitar conflito | Restrição única `agendamentos_quadra_horario_unico` |
| RF06 Confirmar agendamento | Retorno de `agendar_horario()` |
| RF07 Login do proprietário | Supabase Auth e `proprietarios` |
| RF08 Gerenciar quadras | `quadras` (remoção lógica) e policy do proprietário |
| RF09 Disponibilizar quadras | `disponibilidades`, `quadras.ativa` e `bloqueios_quadras` |
| RF10 Consultar agendamentos | `agendamentos` (leitura pelo proprietário) e seus índices |
| RF11 Relatório de locações | Consulta da seção 8 |
| RF12 Cadastro do proprietário | Gatilho `proprietarios_criar_no_cadastro`, `quadras.proprietario_id` e policies por dono |
| RF13 Reservas do cliente ("Meu perfil") | `consultar_reservas()` |
| RF14 Convite da reserva | `convidados`, `ver_convite()`, `entrar_no_convite()`, `convidados_do_telefone()` e `reservas_como_convidado()` |

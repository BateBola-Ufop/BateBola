# Conta do proprietário e testes (local e Studio do Supabase)

Sistema de Agendamento de Quadras de Tênis · guia para a equipe

Os cenários CT06, CT07 e CT08 exigem um proprietário logado. O seed **não cria** esse usuário, porque ele depende do Supabase Auth: cada ambiente precisa do seu. Este guia mostra como criar a conta e como testar, no ambiente local e no projeto da nuvem.

## 1. Dois ambientes, dois proprietários

| | Local (cada máquina) | Remoto (projeto no Supabase) |
| --- | --- | --- |
| Banco | Sobe do zero com as migrations e o seed | O banco "de verdade" da equipe |
| Studio | `http://127.0.0.1:54323` | Painel em `supabase.com/dashboard` |
| Proprietário | Cada pessoa cria o seu | Criado uma vez pela pessoa que administra o projeto |
| Quem usa | Todos, para os testes dos cenários | Só quem administra; os demais testam localmente |

Pontos que costumam confundir:

- `supabase db pull` e o Git trazem o **schema**. Os dados e os usuários do projeto remoto **não** vêm junto.
- `supabase db reset` apaga o banco local, **inclusive os usuários do Auth**. Depois de cada reset, recrie o proprietário local.
- A senha do proprietário do projeto remoto não circula pelo Slack nem fica no repositório. Ela fica com quem administra, em um gerenciador de senhas.

## 2. Pré-requisitos

- Docker em execução, e o Supabase CLI instalado (`npx supabase`, se ele estiver como dependência do repositório).
- Repositório atualizado (`git pull`), com `supabase/migrations/` e `supabase/seed.sql`.

## 3. Ambiente local

### 3.1 Subir o banco com o seed

```bash
supabase start
supabase db reset
```

O `db reset` recria o banco aplicando as migrations e o seed (detalhes na seção 5). Os endereços locais são os padrões do CLI, e `supabase status` os mostra de novo a qualquer momento:

| Serviço | Endereço |
| --- | --- |
| API (Project URL) | `http://127.0.0.1:54321` |
| Studio | `http://127.0.0.1:54323` |
| Mailpit (e-mails de teste) | `http://127.0.0.1:54324` |
| Banco | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |

A saída do `supabase start` e do `supabase status` também mostra a **publishable key** e a secret key do ambiente local. Elas valem só para a sua máquina.

### 3.2 Criar o usuário proprietário

1. Abra o Studio local (`http://127.0.0.1:54323`).
2. Vá em **Authentication > Users** e clique em **Add user > Create new user**.
3. Informe um e-mail e uma senha de teste (por exemplo, `dono@teste.local` e uma senha qualquer, só local).
4. Marque **Auto Confirm User**. Sem isso, um usuário com e-mail não confirmado não consegue entrar.
5. Copie o **User UID** do usuário criado.

### 3.3 Registrar o usuário como proprietário

No **SQL Editor** do Studio local:

```sql
insert into public.proprietarios (user_id) values ('<User UID copiado>');
```

Sem essa linha, o login funciona, mas o usuário não é proprietário: as policies perguntam `is_proprietario()` e não mostram nada.

### 3.4 Conferir

```sql
select * from public.proprietarios;
```

Deve aparecer uma linha com o UID do usuário. Para confirmar que o login realmente o reconhece como proprietário, use os testes da seção 6.

## 4. Ambiente remoto (Studio na nuvem)

Quem administra o projeto faz uma única vez:

1. No painel do projeto, abra **Authentication > Users** e clique em **Add user > Create new user**.
2. Informe o e-mail e uma senha forte do proprietário e marque **Auto Confirm User**.
3. Copie o **User UID**.
4. No **SQL Editor** do projeto, rode o mesmo `insert` da seção 3.3.
5. Guarde a senha em um gerenciador de senhas.

Se o painel responder "Database error creating new user", uma causa conhecida é um trigger em `auth.users` falhando. O schema deste projeto não cria triggers nessa tabela, então avise o grupo se isso acontecer. Se o cadastro aberto estiver desligado (como deve estar, premissa P7) e a criação pelo painel for recusada por isso, ative-o só o tempo de criar o usuário e desligue de novo.

## 5. Executar o seed (local e remoto)

O seed (`supabase/seed.sql`) cria quadras, disponibilidades e agendamentos **fictícios** para os testes dos cenários. O que ele contém está descrito em [seed-v1.md](seed-v1.md). Ele é dado de teste: nunca o rode em um banco com dados reais.

### 5.1 Localmente (o caminho recomendado)

O seed é aplicado **depois das migrations**, na criação do banco local (`supabase start`) e em todo `supabase db reset`. Para colocar os dados de teste de volta ao estado inicial, rode:

```bash
supabase db reset
```

Depois do reset, recrie o proprietário (seções 3.2 e 3.3): o reset apaga os usuários do Auth local.

Como o seed é carregado, em `supabase/config.toml`:

```toml
[db.seed]
enabled = true
sql_paths = ['./seed.sql']
```

O `supabase init` gera esse bloco, e o caminho é relativo à pasta `supabase/`. Com `enabled = false`, o seed é pulado. Para um reset sem seed, use `supabase db reset --no-seed`.

Para conferir o resultado, no SQL Editor do Studio local:

```sql
select nome from public.quadras;                 -- Quadra 1 e Quadra 3
select count(*) from public.agendamentos;        -- 7
```

Rodar o arquivo de seed **de novo, sem resetar**, falha com "duplicate key value", porque os UUIDs das quadras são fixos. Para repor os dados, use sempre o `db reset`.

### 5.2 Remotamente (projeto na nuvem)

Aplique o seed no remoto só quando a equipe combinar, por exemplo para uma demonstração. O banco remoto é compartilhado, e o seed **não é repetível**: ele usa UUIDs fixos, então uma segunda execução falha. Ele também calcula as datas na hora em que roda ("próxima segunda", "próximo sábado"), então os dados envelhecem: uma semana depois, parte das reservas já terá passado.

Antes, as migrations precisam estar aplicadas no remoto. Há duas formas:

**A) Pelo SQL Editor do painel (funciona em qualquer versão do CLI):**

1. Abra o projeto no painel, em **SQL Editor**.
2. Cole o conteúdo de `supabase/seed.sql` e clique em **Run**.
3. Se aparecer `duplicate key value violates unique constraint`, o seed já foi aplicado: faça a limpeza da seção 5.3 antes.

**B) Pelo CLI:**

```bash
supabase db push --include-seed
```

A flag `--include-seed` do `db push` aplica o seed junto com as migrations pendentes. Dependendo da versão do CLI, o alvo padrão do `db push` é o projeto vinculado ou o ambiente local: confira com `supabase db push --help` e, se a sua versão pedir, indique o alvo (`--linked` ou `--remote`). Não confirmei se o CLI reaplica o seed a cada push, então trate-o como uma execução única.

**Não use `supabase db reset` apontando para o remoto** (`--linked`, `--remote` ou `--db-url`): ele recria o banco da nuvem inteiro e apaga os dados da equipe.

### 5.3 Limpar os dados do seed no remoto

Para repetir o seed, apague antes o que ele criou. No SQL Editor do projeto:

```sql
-- agendamentos primeiro: a FK de quadras é "restrict"
delete from public.agendamentos
 where quadra_id in ('11111111-1111-1111-1111-111111111111',
                     '22222222-2222-2222-2222-222222222222');

-- as disponibilidades saem junto (on delete cascade)
delete from public.quadras
 where id in ('11111111-1111-1111-1111-111111111111',
              '22222222-2222-2222-2222-222222222222');
```

Isso também apaga os agendamentos de teste feitos nessas quadras. Se um teste cadastrou a "Quadra 2" (CT07) no remoto, ela tem outro UUID e precisa ser apagada à parte, depois de apagar os agendamentos dela.

### 5.4 Qual usar

| Situação | O que fazer |
| --- | --- |
| Testar os cenários CT01 a CT08 | Local: `supabase db reset` |
| Repor os dados de teste na sua máquina | Local: `supabase db reset` e recriar o proprietário |
| Demonstração com dados no banco da nuvem | Remoto: rodar o seed no SQL Editor **na véspera**, para as datas relativas ainda estarem no futuro |
| Repetir o seed no remoto | Limpeza da seção 5.3 e depois o seed |

## 6. Como testar

O SQL Editor do Studio roda com um papel privilegiado (`postgres`), que **ignora o RLS**. Para ver o que o app veria, é preciso assumir o papel do cliente ou do proprietário. Há três formas.

### 6.1 Pelo Studio: papel e impersonação de usuário

No Table Editor e no SQL Editor há um seletor de papel (role). Escolha:

- **anon** para ver o que o cliente sem login enxerga: `quadras` (só as ativas) aparece, `agendamentos` é negado.
- **Impersonar o usuário proprietário** para ver o que ele enxerga: tudo em `quadras` e `disponibilidades`, e a leitura de `agendamentos`.

O painel também tem uma prévia chamada **RLS Tester** (em Feature Previews), se estiver disponível no seu projeto.

### 6.2 Pelo SQL, assumindo um papel

Como anônimo (cliente sem login):

```sql
set role anon;
select nome from public.quadras;         -- só quadras ativas
select * from public.agendamentos;       -- deve falhar com permission denied
reset role;
```

Como proprietário (use a seção 6.1 se esta forma não funcionar no seu editor):

```sql
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', '<User UID>', 'role', 'authenticated')::text, true);
select public.is_proprietario();         -- deve ser true
select * from public.agendamentos;       -- lista os agendamentos
rollback;
```

### 6.3 Pela API, com Postman

Os cenários da seção 7 chamam a API do Supabase como o app Flutter faz. Em vez de digitar requisições no terminal, use uma ferramenta de API com a coleção pronta, que guarda o token, calcula as datas e confere o resultado de cada cenário.

1. Instale o **Postman** (ferramenta de referência desta coleção) ou o **Insomnia**, que também importa o arquivo, com os cuidados da seção 7.3.
2. Importe os dois arquivos (sugestão de pasta no repositório: `docs/testes/`):
   - `quadras-tenis.postman_collection.json`: a coleção com os cenários CT01 a CT08.
   - `quadras-local.postman_environment.json`: o ambiente "Supabase local".
3. Selecione o ambiente e preencha as variáveis dele:

| Variável | Valor |
| --- | --- |
| `url` | `http://127.0.0.1:54321` (o Project URL do `supabase status`) |
| `key` | A publishable key do `supabase status` |
| `email` | O e-mail do proprietário criado na seção 3.2 |
| `password` | A senha desse usuário (a variável é do tipo secreto) |

4. Rode a requisição **00 Setup > Login do proprietário**. A resposta traz o `access_token`, e um script o guarda na variável `token`, usada pelas requisições do proprietário. Em seguida, **É proprietário?** deve devolver `true`.

Não salve valores reais no arquivo de ambiente que for para o Git: só os de mentira.

## 7. Cenários que dependem do proprietário

### 7.1 Pelo Postman (CT01 a CT08)

Antes: banco local com o seed recém-aplicado (`supabase db reset`) e o proprietário criado (seções 3.2 e 3.3). Para rodar tudo, use o **Collection Runner** (botão direito na coleção, **Run collection**) ou rode uma pasta por vez. Cada requisição tem testes que mostram **passou** ou **falhou**.

| Pasta | O que faz | Passa quando |
| --- | --- | --- |
| 00 Setup | Login do proprietário e `is_proprietario` | Recebe o token e a resposta é `true` |
| CT01 | Horários livres da Quadra 1 no próximo sábado | Devolve 8h, 10h e 11h, e não 9h |
| CT02 | Agenda a Quadra 1 na próxima quarta, 10h | Status 200 e confirmação com quadra e horário |
| CT03 | Agenda sem telefone | Erro 400 com `DADOS_OBRIGATORIOS` |
| CT04 | Terceiro horário de Carlos na terça; depois em outro dia | `LIMITE_DIARIO`; em outro dia, 200 |
| CT05 | Horário já ocupado (próxima segunda, 9h) | Erro 400 com `HORARIO_OCUPADO` |
| CT06 | Login com senha incorreta (o login correto está no Setup) | Status 400 e nenhum token |
| CT07 | Proprietário cadastra a Quadra 2 e a disponibilidade; o cliente a vê; nome repetido; limpeza | 201, 201, a quadra aparece, 10 horários (8h a 17h), 409 e 204 |
| CT08 | Relatório de hoje até hoje + 14 dias; depois sem login | 6 locações do seed ou mais, sem a reserva mais distante; o anônimo é negado (401 ou 403) |

Observações:

- As datas ("próxima quarta" e as demais) são calculadas por um script da coleção, em UTC, como o banco local e o seed. Não é preciso editar nada.
- **CT02** e a segunda requisição do **CT04** consomem horários: para repetir a rodada, rode `supabase db reset` e recrie o proprietário. O CT07 se limpa sozinho.
- **CT03:** a mensagem muda conforme falte nome ou telefone, mas o código em `details` é `DADOS_OBRIGATORIOS`. A coleção confere o código, não o texto.
- **CT05** testa a duplicidade em sequência. A corrida com dois pedidos simultâneos exige duas sessões ou um script.
- Os cenários CT06 a CT08 só passam com um proprietário válido e `key` e `password` preenchidos no ambiente.

### 7.2 Pelo Supabase CLI (regras de negócio)

O CLI roda testes de banco escritos com pgTAP: `supabase test db` executa os arquivos de `supabase/tests/database/*.test.sql` no banco local. O arquivo `cenarios_ct.test.sql` cobre as regras que **não dependem de login**: CT01 a CT05, as regras de unicidade e de sobreposição do CT07, a contagem do CT08 e os erros de horário passado e de horizonte de 30 dias. São 13 testes.

```bash
supabase db reset        # banco local com o seed recém-aplicado
supabase test db
```

Cada teste roda numa transação que termina em `rollback`, então não deixa dados. Os testes usam datas relativas, como o seed.

Limitações: os testes rodam como `postgres`, portanto **ignoram o login e o RLS**. O CT06 e as permissões (quem lê o quê) ficam no Postman. O teste de CT08 conta as locações de hoje até hoje + 14 dias e espera exatamente 6: se o banco local tiver dados além do seed, o número muda, e o `db reset` resolve.

### 7.3 E o Insomnia?

O Insomnia é um cliente de API como o Postman e importa coleções do Postman nos formatos v2.0 e v2.1: pastas, requisições, variáveis de ambiente e scripts. Mas a coleção deste projeto usa scripts no estilo do Postman (`pm.*`): as datas relativas, o token guardado depois do login e as asserções de cada cenário. A documentação de migração informa que a maioria dos scripts converte, mas que nem toda chamada do Postman tem equivalente e que valores definidos por script em tempo de execução precisam ser testados.

Por isso, ao usar o Insomnia:

1. Importe a coleção e o ambiente (menu de importação, arquivo JSON).
2. Rode **00 Setup > Login do proprietário** e confira se o token foi guardado e se a requisição seguinte o usa.
3. Rode uma requisição de cada tipo (por exemplo, uma do CT01, uma do CT03 e uma do CT08) e confira se as datas foram calculadas e se os testes aparecem.
4. Se um script falhar, o erro aponta a chamada sem suporte: reescreva só essa linha com a API de scripts do Insomnia.

Se algo não converter, as requisições (URL, cabeçalhos e corpo) continuam válidas e dá para usá-las manualmente, preenchendo as datas à mão. A referência para os testes automáticos continua sendo o Postman.

### 7.4 Teste manual pelo Studio

Para ver o que o cliente ou o proprietário enxerga sem ferramenta nenhuma, use a impersonação e as consultas das seções 6.1 e 6.2.

## 8. Problemas comuns

| Sintoma | Causa provável | O que fazer |
| --- | --- | --- |
| Login recusado com e-mail não confirmado | O usuário foi criado sem **Auto Confirm User** | Recriar o usuário marcando a opção |
| Login funciona, mas as listas vêm vazias ou `is_proprietario` é `false` | Faltou o `insert` em `proprietarios`, ou o `db reset` apagou o usuário | Recriar o usuário e repetir a seção 3.3 |
| `permission denied for table ...` como proprietário | O UID inserido não é o do usuário logado | Conferir o UID em Authentication > Users |
| Cadastro da Quadra 2 falha por nome duplicado | Ela já foi criada | Use outro nome ou apague a anterior |
| `Invalid API key` | Chave copiada errada, ou de outro ambiente (local x remoto) | Copiar de novo de `supabase status` ou do painel |
| O usuário sumiu | `supabase db reset` apaga o Auth local | Recriar (seções 3.2 e 3.3) |
| `duplicate key value violates unique constraint` ao rodar o seed | O seed já foi aplicado nesse banco | Local: `supabase db reset`. Remoto: limpeza da seção 5.3 e depois o seed |

## 9. Resumo para os colaboradores

1. `git pull`, `supabase start`, `supabase db reset` (aplica as migrations e o seed; seção 5).
2. Abra o Studio local em `http://127.0.0.1:54323`.
3. Authentication > Users > Add user > Create new user, com **Auto Confirm User** marcado. Copie o User UID.
4. No SQL Editor: `insert into public.proprietarios (user_id) values ('<UID>');`
5. Importe a coleção e o ambiente no Postman, preencha `url`, `key`, `email` e `password`, e rode as pastas CT01 a CT08 (seções 6.3 e 7.1). As regras de banco também rodam com `supabase test db` (seção 7.2).
6. Depois de cada `supabase db reset`, repita os passos 3 e 4.
7. Não use nem peça a senha do proprietário do projeto remoto: teste sempre no ambiente local.

# Seed do schema v1

Sistema de Agendamento de Quadras de Tênis · dados de desenvolvimento e de testes de integração

Este seed é para o schema v1 (`nome_cliente` e `telefone_cliente` dentro de `agendamentos`). O schema está descrito em [schema_bate_bola.md](schema_bate_bola.md).

## 1. Como usar

- Salve o arquivo como `supabase/seed.sql`. Ele roda em `supabase db reset`, no **ambiente local**.
- Os dados são **fictícios**. Nunca use dados reais de clientes no seed.

## 2. Datas relativas

O trigger do banco rejeita horários passados e datas além de 30 dias. Por isso o seed não usa datas fixas: todas são calculadas a partir da segunda-feira da semana atual.

Seja `seg` = `date_trunc('week', current_date)::date`. A semana do PostgreSQL começa na segunda-feira.

| Expressão | Dia | Distância de hoje |
| --- | --- | --- |
| `seg + 7` | Próxima segunda | 1 a 7 dias |
| `seg + 8` | Próxima terça | 2 a 8 dias |
| `seg + 9` | Próxima quarta | 3 a 9 dias |
| `seg + 12` | Próximo sábado | 6 a 12 dias |
| `seg + 21` | Segunda daqui a 3 semanas | 15 a 21 dias |

## 3. O que o seed cria

### Quadras

Os UUIDs são fixos, para os testes poderem referenciá-las.

| UUID | Nome | Descrição |
| --- | --- | --- |
| `11111111-1111-1111-1111-111111111111` | Quadra 1 | Saibro, coberta |
| `22222222-2222-2222-2222-222222222222` | Quadra 3 | Rápida, descoberta |

A "Quadra 2" **não existe de propósito**, para o proprietário poder cadastrá-la no CT07 (o nome da quadra é único).

### Disponibilidades

- Quadra 1 e Quadra 3: segunda a sexta, das 8h às 18h.
- Quadra 1 também abre aos sábados, das 8h às 12h.

### Agendamentos

Os telefones têm só dígitos, com DDD.

| Data | Quadra | Hora | Cliente | Telefone | Usado em |
| --- | --- | --- | --- | --- | --- |
| `seg + 7` | Quadra 1 | 9h | Maria Souza Lima | 31999990001 | CT05 |
| `seg + 7` | Quadra 1 | 10h | João Pereira Alves | 31999990002 | CT05 |
| `seg + 8` | Quadra 1 | 10h | Carlos Eduardo Dias | 31999990000 | CT04 |
| `seg + 8` | Quadra 1 | 11h | Carlos Eduardo Dias | 31999990000 | CT04 |
| `seg + 9` | Quadra 3 | 14h | Ana Clara Rocha | 31999990003 | CT08 |
| `seg + 12` | Quadra 1 | 9h | Beatriz Nogueira Costa | 31999990004 | CT01 |
| `seg + 21` | Quadra 3 | 15h | Eduardo Martins Prado | 31999990005 | CT08 |

## 4. Proprietário

O seed **não cria o proprietário**, porque ele depende do Supabase Auth. Para os cenários que exigem login:

1. Crie o usuário em **Authentication > Users** do Studio local.
2. Insira o `uuid` dele em `public.proprietarios`.

`supabase db reset` apaga os usuários do Auth local, então **recrie o proprietário depois de cada reset**.

O usuário criado no projeto remoto do Supabase não existe nas máquinas locais. Cada pessoa cria o seu.

## 5. Cenários do documento de visão

| Cenário | O que usar do seed | Resultado esperado | Precisa do proprietário |
| --- | --- | --- | --- |
| CT01 | Quadra 1, próximo sábado (janela 8 a 12, 9h ocupada) | Consultar os horários livres mostra 8h, 10h e 11h, e não 9h | Não |
| CT02 | Qualquer horário livre, por exemplo Quadra 1, próxima quarta, 10h | Agendamento criado e confirmação com quadra, data e horário | Não |
| CT03 | Não precisa de dados | Agendar sem telefone falha com `DADOS_OBRIGATORIOS` | Não |
| CT04 | Carlos (31999990000) já tem 10h e 11h na próxima terça, na Quadra 1 | Um terceiro horário no mesmo dia (por exemplo, 12h) falha com `LIMITE_DIARIO`; em outro dia funciona | Não |
| CT05 | Quadra 1, próxima segunda, 9h | Agendar de novo falha com `HORARIO_OCUPADO` | Não |
| CT06 | Nada | Login com e-mail e senha corretos abre a área de gerenciamento | **Sim** |
| CT07 | Não existe "Quadra 2" | O proprietário cadastra a Quadra 2 com a disponibilidade e ela passa a aparecer para os clientes | **Sim** |
| CT08 | Reservas na próxima semana (segunda, terça, quarta e sábado) e uma 15 a 21 dias à frente | Período de hoje até hoje + 14 dias lista 6 locações e não inclui a mais distante | **Sim** |

Observações:

- **CT03:** o código é `DADOS_OBRIGATORIOS`, mas a mensagem muda. Sem telefone, ela é "Informe um telefone válido, com DDD."; sem nome, "Informe o nome completo e o telefone.". Um teste que compare o texto do cenário literalmente vai falhar.
- **CT05:** o seed testa a duplicidade em sequência. A corrida real, com dois pedidos simultâneos, exige duas sessões ou um script, e o seed não a reproduz.
- **CT08:** o cenário original usa novembro de 2026, mas o trigger não deixa o seed criar datas passadas. Por isso o período do teste é relativo a hoje.

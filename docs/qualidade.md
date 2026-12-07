# Qualidade

Resumo do Plano de Gerenciamento da Qualidade (T65). O plano define como o grupo garante e mede a qualidade do BateBola: 12 métricas do produto, 8 do processo e os critérios para aceitar o protótipo (M2) e a entrega (M3). Segue o Guia PMBOK (5ª ed.) e o capítulo 24 do Sommerville (10ª ed.).

| Processo | O que significa aqui | Seção |
| --- | --- | --- |
| Planejar o gerenciamento da qualidade | Definir padrões, métricas e responsáveis | [Papéis](#papéis), [produto](#métricas-do-produto), [processo](#métricas-do-processo) |
| Realizar a garantia da qualidade | Prevenir defeitos durante o trabalho | [Garantia](#garantia-da-qualidade) |
| Controlar a qualidade | Testar, inspecionar e registrar defeitos | [Controle](#controle-da-qualidade), [aceitação](#aceitação-das-entregas) |

**Fora deste plano:** o Backlog v2 ([#71](https://github.com/BateBola-Ufop/BateBola/issues/71)), com o que ficou fora do escopo deste trabalho.

## Papéis

A qualidade é de todo o grupo, mas cada pessoa responde por uma parte. Ninguém revisa o próprio código.

| Pessoa | Papel | Responde por |
| --- | --- | --- |
| Jasmin | Product Manager e Dev geral | Este plano, critérios de aceitação nas issues, aceite do M2 e do M3, acompanhamento semanal das métricas, aprovação de mudanças |
| Eduarda | UI/UX Designer | Validação do protótipo, cenários CT01–CT13, testes de compatibilidade, usabilidade (RNF03, RNF04) |
| Guilherme | Dev banco de dados / back-end | Integridade dos dados: restrições, RLS e regras de reserva no banco (RNF06, RNF07, RNF08) |
| João Pedro | Dev geral (integração e qualidade) | CI, testes automatizados, publicação no GitHub Pages, desempenho (RNF05, RNF09) |
| Vitor | Dev front-end | Responsividade, textos em português e estados de tela (RNF02, RNF03, RNF11) |
| Quem revisa um PR | Qualquer integrante, menos o autor | Conferir os critérios de aceitação da issue, não só o código |

## Métricas do produto

Cada métrica tem meta verificável e vem de um requisito ou cenário de teste. A medição acontece antes do M2 e de novo antes do M3.

| ID | Critério | Meta | Como medir | Responsável | Origem |
| --- | --- | --- | --- | --- | --- |
| Q01 | Funcionalidade | 13 de 13 cenários de teste aprovados | Executar CT01–CT13 na versão publicada (T36) | Eduarda | CT01–CT13 |
| Q02 | Consistência das reservas | 0 reservas duplicadas, mesmo com 2 pedidos simultâneos | Teste da função de reserva (T35) e CT05 | Guilherme e João Pedro | RNF08, CT05, R01 |
| Q03 | Regra de 2 horários por dia | 100% das 3ª reservas no mesmo dia e telefone recusadas | Teste automatizado (T35) e CT04 | João Pedro | RF04, CT04 |
| Q04 | Usabilidade | Reserva em até 3 telas | Contar as etapas da reserva na versão publicada (T36) | Eduarda | RNF04, R09 |
| Q05 | Desempenho | Lista de quadras e horários em até 3 s | DevTools com rede "Fast 4G", na versão publicada (T37) | João Pedro | RNF05 |
| Q06 | Compatibilidade | 6 de 6 combinações sem erro bloqueante (Chrome, Edge e DuckDuckGo, no celular e no computador) | Roteiro da T37 | Eduarda | RNF02 |
| Q07 | Responsividade | Telas usáveis de 360 a 1440 px, sem rolagem horizontal | Modo responsivo do DevTools em 360, 768 e 1440 px | Vitor | RNF03 |
| Q08 | Segurança | 100% das rotas do painel bloqueadas sem login; senha errada não entra | CT06 e acesso direto pela URL sem sessão | Guilherme | RNF06, CT06 |
| Q09 | Privacidade | 0 consultas públicas retornam nome ou telefone de clientes | Consultar `agendamentos` com a chave pública deve voltar vazio ou negado | Guilherme | RNF07 |
| Q10 | Idioma | 100% dos textos em português; datas como 20/11/2026 | Inspeção das telas na T36 | Vitor | RNF11 |
| Q11 | Disponibilidade | Site abre nos dias 11 e 15/12; Supabase ativo | Abrir a URL publicada e usar o sistema toda semana | João Pedro | RNF09, R07, R08 |
| Q12 | Defeitos na entrega | 0 defeitos de severidade crítica ou alta abertos | Issues com a label `bug`, pela [tabela de severidade](#registro-de-defeitos) | Jasmin | — |

### Resultado na entrega (06/12)

| ID | Resultado | Situação |
| --- | --- | --- |
| Q01 | 13 de 13 cenários aprovados na versão publicada ([registro](testes-manuais.md)) | Atendida |
| Q02 | Só a primeira de duas reservas simultâneas é gravada (CT05 e testes automatizados) | Atendida |
| Q03 | A 3ª reserva no mesmo dia e telefone é recusada (CT04 e testes automatizados) | Atendida |
| Q04 | Reserva em 3 etapas: quadra e horário, responsável e resumo | Atendida |
| Q05 | A lista de quadras chegou do Supabase em 0,4 s na versão publicada (Chrome, rede 4G, sem a limitação "Fast 4G") | Atendida |
| Q06 | 6 de 6 combinações sem erro bloqueante: Chrome, Edge e DuckDuckGo, no celular e no computador (Windows e Linux) | Atendida |
| Q07 | Testes automatizados abrem as telas em 360, 600, 1280, 1440 e 1920 px, e as telas do celular sem estouro de layout | Atendida |
| Q08 | Rotas do painel pedem login; senha errada não entra (CT06) | Atendida |
| Q09 | Com a chave pública, as tabelas `agendamentos` e `convidados` respondem "permissão negada"; o link do convite mostra só o primeiro nome. A busca pelo telefone segue o risco aceito em P14 | Atendida |
| Q10 | Textos em português e datas no formato brasileiro | Atendida |
| Q11 | Site publicado e Supabase ativo em 06/12 | Atendida até a entrega; repetir em 11 e 15/12 |
| Q12 | Nenhuma issue de bug aberta | Atendida |

## Métricas do processo

Revisadas na reunião semanal (T43), com dados do GitHub, do quadro do projeto e da planilha de custos.

| ID | Critério | Meta | Fonte do dado | Responsável |
| --- | --- | --- | --- | --- |
| P01 | Revisão de código | 100% dos merges na `main` por PR com 1 aprovação de outra pessoa | Proteção da `main` e histórico de PRs | Jasmin |
| P02 | Integração contínua | 100% dos PRs com análise e testes passando antes do merge (a partir da T06) | GitHub Actions | João Pedro |
| P03 | Critérios de aceitação | 100% das histórias com cenários Dado/Quando/Então | Issues das HU01–HU10 | Jasmin |
| P04 | Rastreabilidade | 100% das tasks ligadas a um épico e rastreadas a HU, RF, RNF, CT ou risco | Sub-issues e campo "Rastreio" | Jasmin |
| P05 | Precisão das estimativas | Desvio de até 25% por épico entre horas reais e estimadas | Campos "Estimativa (h)" e "Horas reais" do quadro | Jasmin |
| P06 | Prazo | Nenhuma task do caminho crítico com mais de 1 dia de atraso; SPI ≥ 0,9 nos marcos | Quadro do projeto e GanttProject | Jasmin |
| P07 | Custo | CPI ≥ 0,9 em cada fase | Aba Controle da planilha de custos | Jasmin |
| P08 | Controle de escopo | 100% das mudanças registradas como solicitação de mudança antes de virar código | Issues com a label `mudanca` | Jasmin |

## Garantia da qualidade

Atividades que previnem defeitos enquanto o trabalho acontece.

| Atividade | Como funciona | Onde está |
| --- | --- | --- |
| Critérios de aceitação antes de codificar | Cada história tem cenários Dado/Quando/Então na issue | Issues das HU01–HU10 (T51) |
| Definition of Ready | A task só começa com "pronto quando", estimativa, papel e dependências resolvidas | [CONTRIBUTING](../CONTRIBUTING.md) |
| Definition of Done | Critérios atendidos, PR revisado, CI passando, sem chaves no código, textos em português, docs atualizados, horas reais preenchidas | [CONTRIBUTING](../CONTRIBUTING.md) e template de PR |
| Revisão de código obrigatória | A `main` só recebe código por PR com 1 aprovação | Proteção da `main` (T03) |
| Integração contínua | Cada PR roda análise estática e testes; cada merge publica no GitHub Pages | T06 e T07 |
| Regras de negócio no banco | Restrição única por quadra, data e hora; limite diário e validações em funções do PostgreSQL | Migrações do Supabase (T14, T27) |
| Padrões técnicos comuns | Decisões aprovadas pelo grupo | [Decisões técnicas](decisoes.md) (T50) |
| Validação do design antes do código | Protótipo revisado pelo grupo e por usuários; briefing de design | T12, T64 |
| Controle de mudanças | Funcionalidade nova só entra por solicitação de mudança, com impacto em horas, prazo e riscos | Template "Solicitação de mudança" |
| Acompanhamento semanal | A reunião revisa as métricas, o cronograma e os riscos | T43 |

## Controle da qualidade

O controle mede o resultado com testes e inspeções, e cada defeito vira uma issue.

| Verificação | O que cobre | Task | Quando |
| --- | --- | --- | --- |
| Testes automatizados do app | Cálculo de horários livres e telas principais (`flutter_test`) | T34, T59 | Em todo PR, pelo CI |
| Testes das regras no banco | Limite de 2 por dia, horário ocupado e reservas simultâneas | T35 | Em todo PR que mexe no banco |
| Cenários de teste | CT01–CT08 na versão publicada, com resultado registrado | T36 | Antes do M2 e do M3 |
| Compatibilidade e desempenho | 3 navegadores, celular e computador, tempo de carga | T37 | Antes do M2 |

### Registro de defeitos

Todo defeito vira uma issue com o template **Bug** (passos, resultado esperado, resultado obtido, navegador e cenário). A severidade define a prioridade e se o defeito bloqueia a entrega.

| Severidade | Definição | Exemplo | Bloqueia a entrega? |
| --- | --- | --- | --- |
| Crítica | Quebra uma regra do enunciado ou expõe dados | Duas reservas no mesmo horário; nome e telefone visíveis ao público | Sim |
| Alta | Impede um fluxo principal | Cliente não consegue reservar; proprietário não gera o relatório | Sim |
| Média | Atrapalha, mas há contorno | Filtro de data não limpa; mensagem de erro genérica | Não, mas entra no M3 se der |
| Baixa | Estética ou texto | Alinhamento, erro de digitação | Não |

Defeitos críticos e altos são corrigidos antes de qualquer task nova (T39). Cada correção refaz o cenário de teste que falhou.

## Aceitação das entregas

| Entrega | Data | Aceita quando |
| --- | --- | --- |
| M2 – Protótipo funcional | 02/12/2026 | As 11 funcionalidades do enunciado funcionam na versão publicada; CT01–CT08 executados; Q02, Q03, Q08 e Q09 atendidas; nenhum defeito crítico aberto |
| M3 – Entrega no Moodle | 06/12/2026 | Q01–Q12 medidas e atendidas; P01–P08 relatadas no relatório final; PDF com os 7 artefatos, introdução, conclusão e link do GitHub; nenhum defeito crítico ou alto aberto |

### Integração com riscos, cronograma e custos

- **Riscos:** as métricas são sinais de alerta dos [riscos](riscos.md). Q02 e Q03 monitoram o R01; Q11, o R07 e o R08; Q04 a Q07, o R09; P01 e P02, o R06; P05 e P06, o R03; P08, o R10.
- **Cronograma:** o controle da qualidade ocupa as atividades 6.1 a 6.3 do [cronograma](cronograma.md). Este plano é a atividade 1.8.
- **Custos:** a [planilha](custos.md) prevê 20 h de testador (R$ 1.708,60) e 8 h para este plano. A **prevenção** está na revisão de código, no CI e nos critérios de aceitação; a **avaliação**, nas T34–T37; e a **falha**, nas 12 h reservadas para correções (T39).

### Melhoria contínua

Na reunião semanal, cada métrica fora da meta vira uma ação com responsável. No fim do projeto, as lições aprendidas (T46) comparam as metas com o resultado: quais defeitos passaram pelos testes, quanto tempo foi gasto com correções e o que o grupo faria diferente.

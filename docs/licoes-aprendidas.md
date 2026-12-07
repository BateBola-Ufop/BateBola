# BateBola — Lições aprendidas (T46)

Versão consolidada em 06/12/2026.

As principais lições vieram da integração do código: PRs empilhados, CI tardio e conflitos resolvidos na pressa. A dependência do banco foi contornada com dados simulados.

## Riscos que ocorreram

Quatro dos dez riscos do plano ocorreram até 03/12; o R08 (falha na publicação) não ocorreu porque a publicação automática funcionou na primeira execução.

| Risco | O que aconteceu | Resposta e resultado |
| --- | --- | --- |
| R03 Estimativas otimistas | O M2 (17/11) passou sem código no repositório; o cronograma foi replanejado em 24/11 (T52) | Cortes de escopo propostos (T24, T33, T38 menor, T63 só cores e fonte) e tasks redistribuídas entre Jasmin Cordeiro, Guilherme e João Pedro |
| R02 Atraso na integração Flutter + Supabase | A camada de acesso ao banco (T58) só começou em 04/12, no último dia da reserva de contingência | Contingência funcionou: as telas foram feitas com `DadosSimulados` e os pontos de troca marcados `TODO(back-end)`; a integração foi concluída em 04/12 (#98 a #102) |
| R06 Conflitos no Git | Os PRs #88 e #90 tiveram conflito; a resolução do #88 pelo editor do GitHub quebrou o CI duas vezes (chave a mais e falta de quebra de linha) | Conflitos resolvidos e testados localmente antes do merge; 99 testes passando na `main` em 05/12 |
| R10 Escopo fora do backlog | Regras novas entraram no código e no banco sem solicitação de mudança: 30 dias de antecedência, bloqueio de horário passado e nome com sobrenome | Registradas como premissas P10 a P13 no documento de visão |

## Lições

A maior parte das lições é de processo, não de tecnologia: o que travou o grupo foi a ordem em que as coisas foram feitas.

| Situação | Lição | O que fazer diferente |
| --- | --- | --- |
| CI e publicação automática (T06, T07) só entraram em 03/12, depois de 9 PRs abertos | Sem CI, os erros de formatação e de teste só apareciam na revisão local | Configurar CI e publicação na primeira semana, antes do primeiro PR de código |
| 9 PRs do front-end abertos em pilha, todos com base na `main` | Cada merge mudava o diff do seguinte, a regra de aprovação antiga descartava as aprovações e 6 PRs entraram com bypass | PRs pequenos mergeados em sequência, um por vez, em vez de vários abertos ao mesmo tempo |
| Issues fechadas antes do código entrar (#8, #16, #19, #20, #43, #44, #46) | O quadro mostrava como pronto o que ainda não estava na `main` | Fechar a issue só pelo `Closes #` do PR, no merge |
| Funções de reserva e de horários livres prontas no banco, mas T27 e T57 abertas | O quadro também mostrava como pendente o que já estava feito | Atualizar o quadro na reunião semanal (T43) |
| Projeto Flutter criado com 5 plataformas, texto do template e lints padrão (PR #80) | Faltava um guia comum para criar e rodar o projeto | Guia de primeira execução no repositório (`docs/primeira-execucao.md`) desde o início |
| Integrantes com versões diferentes do Flutter; a 3.47 mudou o pacote `material` | Avisos diferentes em cada máquina | Versão fixada (3.50.1) no README e no CI |
| Um commit de infraestrutura foi direto na `main` com permissão de admin | As issues #13 e #14 não fecharam sozinhas e a regra de revisão foi furada | PR também para infraestrutura e documentação |
| Repositório criado na conta pessoal da PM | O endereço do site levava o nome de uma pessoa; a transferência em 03/12 exigiu trocar links | Criar a organização do grupo antes do primeiro commit |
| Conflitos resolvidos pelo editor do GitHub | Sem rodar os testes, o CI quebrou duas vezes no mesmo PR | Resolver conflitos na máquina e rodar `flutter test` antes de subir |
| Premissa P7 ("a conta do proprietário é criada pela equipe") e a instrução do schema de desligar o cadastro no Supabase | Cada proprietário novo dependia da equipe, e todos viam as quadras e os clientes de todos; o furo só apareceu quando o grupo testou o sistema como um proprietário de verdade | Testar cedo o fluxo de ponta a ponta com o papel de cada usuário; a premissa foi revisada pela mudança #112, com cadastro pelo site e dados separados por proprietário |
| Telas feitas com dados simulados enquanto o banco não ficava pronto | A contingência do R02 deixou o front-end avançar sem esperar o back-end | Manter: definir cedo a interface dos dados e simular atrás dela |
| Revisão local de cada PR (format, analyze, test e teste manual) | Pegou problemas que o diff não mostrava: telefone com 10 ou 11 dígitos, placeholders na descrição, conflitos entre PRs | Manter, agora com o CI fazendo a parte automática |

## Horas estimadas × reais

O quadro tem 244 h estimadas em 65 tasks. A consolidação disponível por pacote soma 224 h reais, 20 h abaixo da estimativa (8,20%). Isso é uma comparação de esforço, não o CPI oficial: os custos reais por papel e o valor agregado por fase não estão detalhados o suficiente para fechar o valor agregado.

| Pacote da EAP | Tasks | Estimativa (h) | Horas reais (h) |
| --- | --- | --- | --- |
| Pacote da EAP | Tasks | Estimativa (h) | Horas reais (h) | Variação |
| --- | ---: | ---: | ---: | ---: |
| 1 Gerenciamento do projeto | 12 | 44 | 38 | 13,64% abaixo |
| 2 Protótipo, banco e ambiente | 26 | 76 | 70 | 7,89% abaixo |
| 3 Módulo do proprietário | 8 | 30 | 32 | 6,67% acima |
| 4 Módulo do cliente | 8 | 38 | 35 | 7,89% abaixo |
| 5 Agendamentos e relatório | 3 | 18 | 12 | 33,33% abaixo |
| 6 Testes, correções e publicação | 8 | 38 | 37 | 2,63% abaixo |
| **Total** | **65** | **244** | **224** | **8,20% abaixo** |

O pacote 5 apresenta uma diferença absoluta superior à meta de 25% para precisão das estimativas; convém confirmar se as 12 h incluem todo o trabalho previsto. Esta tabela mede esforço, não desempenho de prazo.

**CPI:** ainda não calculável com segurança. Para AC, faltam as horas reais discriminadas por papel/taxa horária em cada pacote (e os custos efetivos de infraestrutura, se incluídos). Para EV, falta registrar o percentual ou valor das entregas efetivamente aceitas por fase na data de medição.

**SPI:** ainda não calculável com segurança. São necessários EV por fase e PV até a mesma data de medição, com a linha de base do cronograma aplicável (original ou replanejada) e a data de status. As horas reais totais, sozinhas, não medem prazo.

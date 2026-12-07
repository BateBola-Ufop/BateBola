# Cronograma

Resumo do Gerenciamento do Tempo entregue no Moodle. O arquivo do GanttProject está nesta pasta.

> **Replanejamento registrado em 24/11 (T52, issue #64).** O arquivo editável [Cronograma.gan](Cronograma.gan) e a imagem exportada [Cronograma.png](Cronograma.png) estão nesta pasta. A imagem registra a visualização do cronograma; use o `.gan` para consultar ou editar o plano.

## Como o cronograma é gerenciado

- **Metodologia híbrida:** marcos e escopo mínimo fixos, com acompanhamento em ciclos semanais.
- **Ferramentas:** GanttProject para datas, dependências e caminho crítico; GitHub (issues e quadro do projeto) para as tasks.
- **Unidades:** duração em dias úteis; esforço em horas, a 4 h por pessoa por dia útil.
- **Calendário:** segunda a sexta; feriados de 12/10, 02/11 e 20/11 sem trabalho.
- **Controle:** reunião semanal compara o andamento com a linha de base. Desvios que afetam um marco viram solicitação de mudança.

## Marcos

| Marco | Data planejada | Realizado |
| --- | --- | --- |
| M1 – Planejamento concluído | 23/10/2026 | 23/10/2026: visão, requisitos, EAP, cronograma, custos, riscos e qualidade |
| M2 – Protótipo funcional | 17/11/2026 (original); 02/12/2026 (replanejado) | 03/12/2026 com dados simulados; integração com o Supabase em 04/12/2026 |
| M3 – Entrega no Moodle | 04/12/2026 (planejado); prazo final 06/12/2026 | 06/12/2026 |

### Gantt exportado

![Cronograma do projeto exportado do GanttProject](Cronograma.png)

*Figura: visualização do cronograma exportada do arquivo editável `Cronograma.gan`.*

## Atividades, dependências e responsáveis (replanejado)

Extraído do [Cronograma.gan](Cronograma.gan), com a linha de base do replanejamento de 24/11. Durações em dias úteis, sem os feriados de 12/10, 02/11 e 20/11.

| EAP | Atividade | Dias | Início | Término | Depende de | Responsáveis |
| --- | --- | ---: | --- | --- | --- | --- |
| 1 | **Gerenciamento do Projeto (artefatos PMBOK)** | 13 | 30/09 | 19/10 | — | — |
| 1.1 | Reunião de kickoff e definição de premissas | 1 | 30/09 | 30/09 | — | Jasmin, Eduarda, Guilherme, João Pedro, Vitor |
| 1.2 | Documento de visão | 2 | 01/10 | 02/10 | 1.1 | Jasmin |
| 1.3 | Documento de requisitos (RF e RNF) | 3 | 05/10 | 07/10 | 1.2 | Jasmin |
| 1.4 | Estrutura Analítica do Projeto (EAP) | 2 | 08/10 | 09/10 | 1.3 | Jasmin |
| 1.5 | Cronograma | 2 | 12/10 | 14/10 | 1.4 | Jasmin |
| 1.6 | Planilha de custos | 2 | 14/10 | 15/10 | 1.5 | Jasmin |
| 1.7 | Plano de gerenciamento de riscos | 2 | 14/10 | 15/10 | 1.5 | Jasmin |
| 1.8 | Plano de gerenciamento da qualidade | 2 | 14/10 | 15/10 | 1.5 | Jasmin |
| — | Marco: Planejamento concluído | 0 | 16/10 | 16/10 | 1.6, 1.7, 1.8 | — |
| 1.9 | Organização do GitHub e replanejamento (T03, T42, T48–T52) | 2 | 23/11 | 24/11 | — | Jasmin |
| 2 | **Projeto do Sistema** | 3 | 24/11 | 26/11 | — | — |
| 2.1 | Fluxos, guia visual e protótipo das telas (T53–T56, T10–T12) | 3 | 24/11 | 26/11 | — | Eduarda |
| 2.2 | Modelagem do banco de dados (T13–T16) | 1 | 24/11 | 24/11 | — | Guilherme |
| 2.3 | Configuração do ambiente: Flutter, Supabase, CI e Pages (T01–T09, T58–T63) | 2 | 24/11 | 25/11 | — | João Pedro, Vitor |
| 3 | **Módulo do Proprietário** | 6 | 25/11 | 02/12 | — | — |
| 3.1 | Login do proprietário (T17–T19) | 2 | 25/11 | 26/11 | 2.2 | Guilherme |
| 3.2 | Cadastro e gerenciamento de quadras (T20–T22) | 2 | 26/11 | 27/11 | 2.3 | Vitor |
| 3.3 | Horários de funcionamento e bloqueios (T23, T24) | 2 | 30/11 | 01/12 | 3.2 | Vitor, Guilherme |
| 4 | **Módulo do Cliente** | 5 | 26/11 | 02/12 | — | — |
| 4.1 | Consulta de quadras disponíveis (T62, T25) | 1 | 26/11 | 26/11 | 2.3 | Vitor, Jasmin |
| 4.2 | Consulta de horários disponíveis (T57, T26) | 1 | 27/11 | 27/11 | 4.1 | Guilherme, Jasmin |
| 4.3 | Reserva de 1 hora, nome e telefone, sem login (T27–T30) | 2 | 30/11 | 01/12 | 4.2 | Guilherme, João Pedro, Vitor |
| 4.4 | Regra de no máximo 2 horários por dia (T27, T35) | 1 | 02/12 | 02/12 | 4.3 | Guilherme, João Pedro |
| 5 | **Consultas e Relatórios do Proprietário** | 4 | 27/11 | 02/12 | — | — |
| 5.1 | Consulta de agendamentos realizados (T31) | 2 | 27/11 | 30/11 | 3.1 | João Pedro, Jasmin |
| 5.2 | Relatório de locações por período (T32, T33) | 2 | 01/12 | 02/12 | 5.1 | João Pedro, Jasmin |
| — | Marco: Protótipo funcional pronto (M2) | 0 | 02/12 | 02/12 | — | — |
| 6 | **Testes e Qualidade** | 5 | 30/11 | 04/12 | — | — |
| 6.1 | Testes automatizados e funcionais (T34–T37) | 3 | 30/11 | 02/12 | — | João Pedro, Eduarda |
| 6.2 | Correção de defeitos (T39) | 1 | 03/12 | 03/12 | 6.1 | Vitor, Guilherme, João Pedro |
| 6.3 | Publicação final e plano B da apresentação (T40, T41) | 1 | 04/12 | 04/12 | 6.2 | João Pedro, Eduarda |
| 7 | **Encerramento** | 4 | 01/12 | 04/12 | — | — |
| 7.1 | Relatório final em PDF e lições aprendidas (T44–T46) | 3 | 01/12 | 03/12 | — | Jasmin |
| 7.2 | Revisão e empacotamento do .zip (T47) | 1 | 04/12 | 04/12 | 7.1 | Jasmin |
| — | Marco: Entrega no Moodle (M3; prazo final 06/12) | 0 | 04/12 | 04/12 | — | — |

## Linha de base original

| ID | Atividade | Dias | Início | Término |
| --- | --- | --- | --- | --- |
| 1.1–1.8 | Gerenciamento do projeto (visão, requisitos, EAP, cronograma, custos, riscos, qualidade) | 13 | 07/10 | 23/10 |
| 2.1 | Protótipo das telas | 4 | 16/10 | 21/10 |
| 2.2 | Modelagem do banco de dados | 2 | 16/10 | 19/10 |
| 2.3 | Configuração do ambiente (Flutter + GitHub) | 2 | 16/10 | 19/10 |
| 3.1 | Login do proprietário | 3 | 20/10 | 22/10 |
| 3.2 | Cadastro e gerenciamento de quadras | 5 | 22/10 | 28/10 |
| 3.3 | Disponibilização das quadras e horários | 4 | 29/10 | 04/11 |
| 4.1 | Consulta de quadras disponíveis | 2 | 23/10 | 26/10 |
| 4.2 | Consulta de horários disponíveis | 2 | 27/10 | 28/10 |
| 4.3 | Reserva de 1 hora (nome e telefone, sem login) | 4 | 05/11 | 10/11 |
| 4.4 | Regra de no máximo 2 horários por dia | 2 | 11/11 | 12/11 |
| 5.1 | Consulta de agendamentos | 2 | 11/11 | 12/11 |
| 5.2 | Relatório de locações por período | 3 | 13/11 | 17/11 |
| 6.1 | Testes funcionais | 3 | 18/11 | 23/11 |
| 6.2 | Correção de defeitos | 3 | 24/11 | 26/11 |
| 6.3 | Publicação da aplicação | 1 | 27/11 | 27/11 |
| 7.1 | Relatório final em PDF | 3 | 24/11 | 26/11 |
| 7.2 | Revisão e .zip | 1 | 30/11 | 30/11 |
| 7.3 | Reserva de contingência | 4 | 01/12 | 04/12 |

**Caminho crítico original:** 1.1 → 1.2 → 1.3 → 2.1 → 3.2 → 3.3 → 4.3 → 5.1 → 5.2 → 6.1 → 6.2 → 6.3 → 7.2 (36 dias úteis + 4 de reserva). As tasks desse caminho têm a label `caminho-critico`.

## Relação com o GitHub

Cada pacote da EAP virou um épico, e cada atividade foi dividida em tasks de até 2 dias:

| Épico | Pacotes da EAP | Issue |
| --- | --- | --- |
| Épico 0 – Ambiente e infraestrutura | 2.3 | #1 |
| Épico 1 – Projeto do sistema | 2.1, 2.2 | #2 |
| Épico 2 – Módulo do proprietário | 3.1–3.3 | #3 |
| Épico 3 – Módulo do cliente | 4.1–4.4 | #4 |
| Épico 4 – Consultas e relatórios | 5.1, 5.2 | #5 |
| Épico 5 – Testes e qualidade | 6.1–6.3 | #6 |
| Épico 6 – Gerência e encerramento | 1, 7.1, 7.2 | #7 |

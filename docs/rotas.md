# Rotas do front-end

Todas as URLs ficam em `lib/app/router/app_routes.dart` e são registradas em
`lib/app/router/app_router.dart`. No GitHub Pages a URL usa `#` (decisão #5),
por exemplo `.../#/quadras`.

Ao criar uma tela nova: registre a rota nos dois arquivos, troque o
`PlaceholderPage` pela tela real e atualize a tabela abaixo.

## Cliente (não exige login)

| Endereço | Tela | Task | Situação |
| --- | --- | --- | --- |
| `/` | Redireciona para `/quadras` | T09 | Pronta |
| `/quadras` | Lista de quadras ativas | T62, T25 | Simulada |
| `/quadras/:quadraId/horarios` | Painel da quadra ao lado da lista (Figma): faixa de dias e horários livres. Aceita `?data=aaaa-mm-dd` e `&hora=9` | T62, T26 | Simulada |
| `/reserva` | Painel "Adicionar responsável" (nome e telefone) e "Resumo da reserva" (Figma) | T62, T28 | Simulada |
| `/confirmacao` | Painel "Reserva confirmada!" (Figma): Google Agenda e convite para os jogadores | T62, T30 | Simulada |
| `/minhas-reservas` | Minhas reservas: as reservas feitas neste aparelho e a busca pelo telefone (reservas de hoje em diante), com quem confirmou pelo convite, sem login | T72 | Pronta |
| `/convite/:codigo` | Convite da reserva: quadra, horário e confirmados; o amigo confirma presença com nome e telefone | #73 | Pronta |
| `/proprietario/entrar` | Login do proprietário | T18 | Pronta |
| `/proprietario/cadastro` | Cadastro do proprietário (nome do espaço, e-mail e senha) | T67 | Pronta |

"Simulada" significa que a tela funciona com dados de exemplo
(`lib/features/agendamento/data/dados_simulados.dart`). Os pontos que dependem
do back-end estão marcados com `TODO(back-end)`.

As telas `/reserva` e `/confirmacao` recebem os dados pela navegação interna;
se forem abertas direto pelo endereço (ou a página for recarregada), mostram
uma mensagem e um botão para voltar às quadras.

## Proprietário

A proteção por login ainda não existe (`TODO(back-end)` em `app_router.dart`).

| Endereço | Tela | Task | Situação |
| --- | --- | --- | --- |
| `/proprietario/quadras` | Lista as quadras, com nome, descrição e situação | T20 | Simulada |
| `/proprietario/quadras/nova` | Cadastra uma quadra (nome, descrição e horários por dia da semana) | T21, T23 | Simulada |
| `/proprietario/quadras/:quadraId/editar` | Edita uma quadra existente | T21, T23 | Simulada |
| `/proprietario/visao-geral` | Visão geral: números do período e locações por dia da semana | Figma | Pronta |
| `/proprietario/agendamentos` | Lista de agendamentos | T31 | Pronta |
| `/proprietario/agendamentos/:reservaId` | Detalhes de um agendamento, com botão de WhatsApp | Figma | Pronta |
| `/proprietario/relatorios` | Relatório por período | T32 | Provisória |

Ainda não é possível desativar uma quadra pelo painel (T22) nem proteger estas
rotas com login (T19).

## Layout

- Funciona de 360 px (celular) a 1440 px (computador).
- A partir de 900 px o menu fica no topo; abaixo disso vira gaveta lateral.
- O conteúdo tem largura máxima de 1200 px e fica centralizado.
- Constantes em `lib/core/layout/breakpoints.dart`.
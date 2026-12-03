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
| `/quadras` | Lista de quadras | T25 | Provisória |
| `/quadras/:quadraId/horarios` | Horários livres por quadra e data | T26 | Provisória |
| `/reserva` | Formulário de reserva | T28 | Provisória |
| `/confirmacao` | Reserva confirmada | T30 | Provisória |
| `/proprietario/entrar` | Login do proprietário | a confirmar | Provisória |

## Proprietário

A proteção por login ainda não existe (`TODO(back-end)` em `app_router.dart`).

| Endereço | Tela | Task | Situação |
| --- | --- | --- | --- |
| `/proprietario/quadras` | Quadras (listar, cadastrar, editar, desativar, horários) | T20 a T23 | Provisória |
| `/proprietario/agendamentos` | Lista de agendamentos | T31 | Provisória |
| `/proprietario/relatorios` | Relatório por período | T32 | Provisória |

## Layout

- Funciona de 360 px (celular) a 1440 px (computador).
- A partir de 900 px o menu fica no topo; abaixo disso vira gaveta lateral.
- O conteúdo tem largura máxima de 1200 px e fica centralizado.
- Constantes em `lib/core/layout/breakpoints.dart`.
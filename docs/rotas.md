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
| `/quadras` | Tela inicial (Figma): lista de quadras ativas com filtros por cidade ou estado, nome e data, que filtram enquanto se digita, e as seções "Sobre", passos e chamada final | T62, T25 | Simulada |
| `/busca` | Tela de busca (Figma): a busca do topo (de qualquer área, inclusive a do proprietário) e o botão "Buscar" da lista levam para cá. Mesma lista e filtros, sem as seções da home. Aceita `?local=...`, `&busca=...` e `&data=aaaa-mm-dd`. O proprietário logado continua com o menu de proprietário | T25 | Simulada |
| `/quadras/:quadraId/horarios` | Painel da quadra ao lado da lista (Figma): faixa de dias e horários livres. Aceita `?data=aaaa-mm-dd` e `&hora=9` | T62, T26 | Simulada |
| `/reserva` | Painel "Adicionar responsável" (nome e telefone) e "Resumo da reserva" (Figma) | T62, T28 | Simulada |
| `/confirmacao` | Painel "Reserva confirmada!" (Figma): Google Agenda e convite para os jogadores | T62, T30 | Simulada |
| `/minhas-reservas` | A tela não existe mais: o endereço antigo redireciona para `/perfil`, onde as reservas do jogador ficam no histórico de jogos. Depois do login, o jogador vai para `/quadras` | T72 | Redireciona |
| `/perfil` | Meu perfil (Figma 21): dados da conta e, para o jogador, o histórico de jogos (reservas do celular, feitas neste aparelho e jogos em que foi convidado) com os amigos que aceitaram o convite, "Copiar convite" nos próximos jogos e "Ver quem vai jogar" nos convites. Sem conta, volta para `/quadras` | Figma, T72 | Simulada |
| `/fale-conosco` | Página de contato com acesso ao canal público do projeto | | Pronta |
| `/convite/:codigo` | Convite para jogar (Figma, seção Convidado), sem login, em 4 etapas no mesmo endereço: G01 convite (jogo, foto e endereço quando disponíveis, confirmados), G02 formulário (nome e telefone com DDD), G03 presença confirmada ("Acessar o site", "Entrar" que leva ao `/perfil` e "Entrar como proprietário") e G04 convite ignorado (não ocupa vaga) | #73, T27 | Pronta |
| `/proprietario/entrar` | Login do proprietário | T18 | Pronta |
| `/proprietario/cadastro` | Cadastro do proprietário (nome do espaço, e-mail e senha) | T67 | Pronta |

"Simulada" significa que a tela funciona com dados de exemplo
(`lib/features/agendamento/data/dados_simulados.dart`). Os pontos que dependem
do back-end estão marcados com `TODO(back-end)`.

As telas `/reserva` e `/confirmacao` recebem os dados pela navegação interna;
se forem abertas direto pelo endereço (ou a página for recarregada), mostram
uma mensagem e um botão para voltar às quadras.

O botão **Entrar** no cabeçalho e no menu do avatar abre o modal com nome e
celular. Ele identifica o jogador na sessão atual e leva para a lista de quadras;
as reservas dele ficam no **Meu perfil** (`/perfil`). **Anunciar minha quadra** dá acesso ao
fluxo do proprietário, que usa e-mail e senha.

## Proprietário

As telas desta área exigem a sessão do proprietário. O roteador encaminha
quem ainda precisa entrar para `/proprietario/entrar`.

| Endereço | Tela | Task | Situação |
| --- | --- | --- | --- |
| `/proprietario/quadras` | Minhas quadras: cartões com foto, situação (publicada/desativada) e horários; desativar pede confirmação | T20, T22 | Simulada |
| `/proprietario/anunciar` | Endereço antigo do início do anúncio (tela removida): redireciona para `/proprietario/quadras/nova`, pedindo antes o login do proprietário | Figma | Redireciona |
| `/proprietario/quadras/nova` | Anúncio em 5 etapas (Figma): dados, localização (endereço completo), foto, funcionamento (com "Todos os dias" e "Usar horário em todos os dias abertos") e revisão. Breadcrumb "Anunciar quadra › etapa atual". "Anunciar minha quadra" (topo, menu do avatar e gaveta) abre esta tela direto; sem login, abre antes o modal de acesso do proprietário | T21, T23 | Simulada |
| `/proprietario/quadras/:quadraId/editar` | Edita dados, foto, horários de funcionamento e datas bloqueadas | T21, T23 | Simulada |
| `/proprietario/quadras/:quadraId/:resultado` | Confirmação depois de publicar (`publicada`), salvar (`salva`) ou desativar (`desativada`) | Figma | Pronta |
| `/proprietario/visao-geral` | Visão geral do ano: reservas, horas, quadras publicadas, ocupação e reservas por mês | Figma | Pronta |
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

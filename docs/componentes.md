# Componentes comuns (front-end)

Ficam em `lib/core/widgets/` e valem para todas as telas. Antes de criar um
widget novo, veja se já existe um aqui. Cores e espaçamentos vêm de
`lib/core/theme/` (nunca use valores soltos nas telas).

## Guia visual (T63)

Cores, fontes, espaçamentos e raios seguem as variáveis e os estilos de texto
do arquivo **Bate Bola** no Figma.

- `AppColors` (`app_colors.dart`): cada cor traz o nome do token do Figma.
  Principal: `primary` (`#0286BE`, Primary/700); texto: `textPrimary`
  (`#212121`), `textSecondary` (`#616161`), `textHint` (`#9E9E9E`).
- `AppTypography` (`app_typography.dart`): fonte **Montserrat** em todo o app e
  **Montserrat Alternates** no logo (`AppTypography.logo`) e no título grande
  de página (`AppTypography.pageTitle`). Use os estilos do tema
  (`Theme.of(context).textTheme`); a tabela de correspondência com o Figma está
  no próprio arquivo.
- `AppSpacing` (`app_spacing.dart`): espaçamentos de 4 a 48 e raios `radiusSm`
  (8), `radius` (12) e `radiusLg` (16).
- As fontes ficam em `assets/fonts/` (licença OFL em `assets/fonts/OFL.txt`).

| Componente | Arquivo | Uso |
| --- | --- | --- |
| `AppPrimaryButton`, `AppSecondaryButton` | `app_buttons.dart` | Botões da tela |
| `AppTextField` | `app_text_field.dart` | Campo de texto com rótulo e asterisco de obrigatório |
| `AppPhoneField` | `app_phone_field.dart` | Celular com DDD, máscara `(00) 00000-0000` |
| `AppDateField` | `app_date_field.dart` | Campo que abre o calendário do Figma logo abaixo dele, em português (exibe dd/MM/aaaa) |
| `mostrarToast`, `AppToast` | `app_toast.dart` | Toast do Figma ("Snackbar": erro, sucesso, aviso e info) no lugar do snackbar preto. Aparece esmaecendo no canto de cima, à direita, embaixo do cabeçalho; some ao tocar no X ou depois de 5 segundos. Botão de texto opcional, que vai para baixo da mensagem no celular |
| `mostrarCalendario`, `CalendarioMes` | `calendario_suspenso.dart` | Calendário do Figma ("Calendar_responsive"): abre colado embaixo do campo ou botão que o chamou, sem escurecer a tela, e só deixa escolher os dias do período. Usado em todos os campos de data |
| `LoadingView` | `state_views.dart` | Estado de carregamento |
| `ErrorView` | `state_views.dart` | Estado de erro, com botão "Tentar novamente" (`onRetry`) |
| `EmptyView` | `state_views.dart` | Estado vazio, com ação opcional |
| `PageBody` | `lib/core/layout/page_body.dart` | Corpo de página com largura máxima e rolagem |
| `TituloPagina`, `CaixaInfo`, `CartaoContorno`, `EtiquetaSituacao`, `RotuloValor`, `DuasColunas` | `painel_widgets.dart` | Peças das telas do proprietário (Figma P00–P24): título com subtítulo, caixa azul de aviso, cartão com borda, etiqueta "Publicada"/"Desativada", rótulo e valor, duas colunas que empilham em tela estreita |
| `Paginacao` | `core/widgets/paginacao.dart` | Setas e números de página do Figma (atual em azul, "..." entre as distantes). Usada na busca de quadras (8 por página) e no relatório de locações (10 por página) |
| `MenuAvatar` | `lib/core/layout/menu_avatar.dart` | Menu do avatar do topo. Visitante: "Acesse sua conta" e "Anunciar minha quadra". Proprietário logado (Figma "Minha conta"): nome, e-mail, "Meu perfil", Minhas quadras, Agendamentos, Relatórios, Visão geral, Fale conosco e Sair |
| `mostrarAcessoProprietario` | `features/auth/presentation/widgets/modal_acesso_proprietario.dart` | Modal "Gerencie suas quadras!" (login) que troca para "Anuncie suas quadras!" (cadastro) pelo "Clique aqui". Aberta por "Anunciar minha quadra" sem login de proprietário |
| `MeuPerfilPage`, `CartaoJogo` | `features/perfil/presentation/pages/meu_perfil_page.dart` | Tela "Meu perfil" (Figma 21), a mesma para jogador e proprietário: identificação, "Editar perfil" e, para o jogador, "Seu histórico de jogos" com um cartão por jogo e os amigos que aceitaram o convite |
| `EditorJanelas` | `features/quadras/presentation/widgets/editor_janelas.dart` | Dias e horários de funcionamento, com "Todos os dias" (abre ou fecha a semana) e "Usar horário em todos os dias abertos" |

## Janelas do Figma

| Componente | Onde fica | Para quê |
| --- | --- | --- |
| Animação dos modais | `core/widgets/animacao_modal.dart` (`mostrarModalAnimado`) | Todos os modais abrem com fade e crescendo um pouco (no centro) ou descendo (modal de busca), em 260 ms; com "reduzir movimento" no aparelho, só o fade |
| Alert Box | `core/widgets/app_alert_box.dart` (`mostrarAlerta`) | Aviso com ícone, título, mensagem, botão principal e "Fechar". Usado nos erros da reserva |
| Modal Sheet | `core/widgets/app_modal_sheet.dart` (`mostrarModalSheet`) | Janela com título, conteúdo e dois botões. Usada no convite da reserva confirmada |
| Modal de busca | `features/agendamento/presentation/widgets/modal_busca.dart` | Abre ao tocar na busca do topo: cidade ou estado, nome, "Usar minha localização", data e atalhos Hoje/Amanhã |
| `CampoLocal`, `LinkUsarLocalizacao` | `features/agendamento/presentation/widgets/busca_local.dart` | Campo "Buscar por cidade ou estado..." e o link "Usar minha localização" (abre o aviso do Figma, pede a posição ao navegador e preenche a cidade pela geocodificação reversa da BigDataCloud; se não der, leva o cursor ao campo de cidade com um aviso), na tela inicial e no modal |
| `CamposEndereco`, `ControlesEndereco` | `features/quadras/presentation/widgets/campos_endereco.dart` | Endereço da quadra na ordem do Figma (P04 "Onde a quadra fica?"): CEP e Cidade, Estado (lista com os nomes) e Bairro, Rua / avenida e Número, e Complemento. Usado na etapa "Localização" do anúncio e na edição |

As etapas da reserva (horários, responsável, resumo e confirmada) abrem num
painel ao lado da lista de quadras; no celular, o painel aparece sozinho.

## Validadores e formatação

- `Validators.required`, `Validators.phone` e `Validators.onlyDigits` em `lib/core/utils/validators.dart`.
- Para guardar o telefone padronizado, use `Validators.onlyDigits(controller.text)`.
- `Formatters.date` e `Formatters.dateLong` em `lib/core/utils/formatters.dart`.
- `hojeEmBrasilia()` em `lib/core/utils/data_hora.dart`. Veja `docs/idioma-e-datas.md`.
- `ServicoLocalizacao.atual` em `lib/core/utils/localizacao/servico_localizacao.dart`: descobre a cidade da pessoa (`navigator.geolocation` + BigDataCloud, sem chave). Fora da web sempre falha; os testes trocam por um falso.
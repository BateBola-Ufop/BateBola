import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/layout/menu_avatar.dart';
import '../../core/layout/responsive_scaffold.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/fale_conosco_page.dart';
import '../../core/widgets/not_found_page.dart';
import '../../features/agendamento/data/agendamento_repositorio.dart';
import '../../features/agendamento/domain/reserva.dart';
import '../../features/agendamento/presentation/pages/confirmacao_page.dart';
import '../../features/agendamento/presentation/pages/convite_page.dart';
import '../../features/agendamento/presentation/pages/horarios_page.dart';
import '../../features/agendamento/presentation/pages/lista_quadras_page.dart';
import '../../features/agendamento/presentation/pages/reserva_page.dart';
import '../../features/agendamento/presentation/widgets/modal_busca.dart';
import '../../features/agendamento/presentation/widgets/modal_entrada_jogador.dart';
import '../../features/auth/data/autenticacao.dart';
import '../../features/auth/presentation/pages/cadastro_page.dart';
import '../../features/auth/presentation/pages/entrar_page.dart';
import '../../features/auth/presentation/widgets/modal_acesso_proprietario.dart';
import '../../features/painel/presentation/pages/agendamentos_page.dart';
import '../../features/painel/presentation/pages/detalhes_agendamento_page.dart';
import '../../features/perfil/presentation/pages/meu_perfil_page.dart';
import '../../features/perfil/presentation/pages/perfil_proprietario_page.dart';
import '../../features/quadras/data/cadastro_de_quadras.dart';
import '../../features/quadras/presentation/pages/anunciar_quadra_page.dart';
import '../../features/quadras/presentation/pages/editar_quadra_page.dart';
import '../../features/quadras/presentation/pages/painel_quadras_page.dart';
import '../../features/quadras/presentation/pages/resultado_quadra_page.dart';
import '../../features/relatorios/presentation/pages/relatorio_page.dart';
import '../../features/visao_geral/presentation/pages/visao_geral_page.dart';
import 'app_routes.dart';

const _menuCliente = [
  NavItem(label: 'Quadras', path: AppRoutes.quadras, icon: Icons.sports_tennis),
  NavItem(
    label: 'Meu perfil',
    path: AppRoutes.perfil,
    icon: Icons.person_outline,
  ),
  NavItem(
    label: 'Anunciar minha quadra',
    path: AppRoutes.proprietarioQuadraNova,
    icon: Icons.storefront_outlined,
  ),
];

/// Atalhos do perfil do proprietário e da gaveta no celular.
const _menuProprietario = [
  NavItem(
    label: 'Minhas quadras',
    path: AppRoutes.proprietarioQuadras,
    icon: Icons.sports_tennis,
  ),
  NavItem(
    label: 'Agendamentos',
    path: AppRoutes.proprietarioAgendamentos,
    icon: Icons.calendar_today_outlined,
  ),
  NavItem(
    label: 'Relatórios',
    path: AppRoutes.proprietarioRelatorios,
    icon: Icons.bar_chart,
  ),
  NavItem(
    label: 'Gerenciar Quadras',
    path: AppRoutes.proprietarioVisaoGeral,
    icon: Icons.dashboard_outlined,
  ),
  NavItem(
    label: 'Anunciar minha quadra',
    path: AppRoutes.proprietarioQuadraNova,
    icon: Icons.add,
  ),
];

/// Abre o modal de busca do topo e leva à lista de quadras filtrada.
Future<void> _abrirBusca(BuildContext context) async {
  final busca = await mostrarModalBusca(
    context,
    hoje: AgendamentoRepositorio.atual.hoje(),
  );
  if (busca == null || !context.mounted) return;
  context.go(
    AppRoutes.quadrasComBusca(
      busca.texto,
      local: busca.local,
      data: busca.data,
    ),
  );
}

ButtonStyle _estiloBotaoTopo(BuildContext context) => FilledButton.styleFrom(
  minimumSize: const Size(0, 40),
  visualDensity: VisualDensity.standard,
  padding: const EdgeInsets.symmetric(horizontal: 16),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  textStyle: Theme.of(context).textTheme.labelLarge,
);

/// Links do menu do avatar do proprietário (Figma "Minha conta").
final _atalhosProprietario = [
  for (final item in _menuProprietario)
    if (item.path != AppRoutes.proprietarioQuadraNova) item,
];

/// Páginas do cliente montadas sobre a lista de quadras (com o rodapé dela).
bool _temRodapeFigma(String caminho) =>
    caminho == AppRoutes.quadras ||
    caminho == AppRoutes.busca ||
    caminho.startsWith('${AppRoutes.quadras}/') ||
    caminho == AppRoutes.reserva ||
    caminho == AppRoutes.confirmacao;

/// Cria o roteador do app. A área do proprietário só abre com login (T19):
/// sem login, qualquer rota de `/proprietario/` leva à tela de entrar e, depois
/// do login, volta para a página pedida.
GoRouter createAppRouter({Autenticacao? autenticacao}) {
  final auth = autenticacao ?? Autenticacao.atual;
  final jogador = ValueNotifier<DadosJogador?>(null);

  // O atalho "Gerenciar Quadras" depende de o proprietário já ter concluído
  // uma quadra: consulta ao entrar (ou ao abrir o app já logado) e esquece ao
  // sair.
  final cadastro = CadastroDeQuadras.atual..limpar();
  void sincronizarCadastro() {
    if (auth.logado) {
      cadastro.atualizar();
    } else {
      cadastro.limpar();
    }
  }

  var estavaLogado = auth.logado;
  auth.addListener(() {
    // O Supabase também avisa ao renovar o token: só consulta quando o login
    // muda de fato.
    if (auth.logado == estavaLogado) return;
    estavaLogado = auth.logado;
    sincronizarCadastro();
  });
  sincronizarCadastro();

  /// Login do jogador. Depois dele, a pessoa vai para a lista de quadras (ou
  /// para [depois]); as reservas dela ficam no "Meu perfil" (histórico).
  Future<void> entrarJogador(
    BuildContext context, {
    String depois = AppRoutes.quadras,
  }) async {
    final dados = await mostrarEntradaJogador(
      context,
      // "Entrar como proprietário" abre o acesso do proprietário e, com o
      // login feito, segue para a área dele.
      onEntrarProprietario: () async {
        if (!context.mounted) return;
        final entrou = await mostrarAcessoProprietario(context);
        if (entrou && context.mounted) {
          context.go(AppRoutes.proprietarioQuadras);
        }
      },
    );
    if (dados == null || !context.mounted) return;
    jogador.value = dados;
    context.go(depois);
  }

  Future<void> sair(BuildContext context) async {
    jogador.value = null;
    if (auth.logado) {
      await auth.sair();
    } else {
      context.go(AppRoutes.quadras);
    }
  }

  Widget estrutura(
    BuildContext context,
    GoRouterState state,
    Widget child, {
    bool painel = false,
  }) {
    final conta = jogador.value;
    final proprietario = auth.logado;
    final logado = proprietario || conta != null;
    // "Anunciar minha quadra" abre direto a primeira etapa do cadastro. Sem
    // login de proprietário, abre antes o acesso (entrar ou criar conta); se
    // o login falhar, a pessoa continua no modal, com a mensagem de erro.
    Future<void> anunciar() async {
      if (!auth.logado && !await mostrarAcessoProprietario(context)) return;
      if (context.mounted) context.go(AppRoutes.proprietarioQuadraNova);
    }

    void entrar() => entrarJogador(context);
    void navegar(String caminho) {
      if (caminho == AppRoutes.proprietarioQuadraNova) {
        anunciar();
      } else if (caminho == AppRoutes.perfil && !logado) {
        entrarJogador(context);
      } else {
        context.go(caminho);
      }
    }

    final avatar = MenuAvatar(
      nome: proprietario ? auth.nomeEspaco ?? 'Minha conta' : conta?.nome,
      detalhe: proprietario
          ? auth.email
          : (conta == null ? null : Formatters.phone(conta.telefone)),
      onEntrar: entrar,
      onAnunciar: anunciar,
      onContato: () => context.go(AppRoutes.faleConosco),
      atalhos: proprietario ? _atalhosProprietario : const [],
      onAtalho: context.go,
      caminhoAtual: state.uri.path,
      caminhoPerfil: AppRoutes.perfil,
      onPerfil: () => context.go(AppRoutes.perfil),
      onSair: () => sair(context),
    );
    final botaoEntrar = FilledButton(
      key: const Key('entrar-topo'),
      onPressed: entrar,
      style: _estiloBotaoTopo(context),
      child: const Text('Entrar'),
    );

    return AcoesRodape(
      onVerQuadras: () => context.go(AppRoutes.quadras),
      onAnunciar: anunciar,
      naListaDeQuadras: state.uri.path == AppRoutes.quadras,
      child: ResponsiveScaffold(
        // O proprietário também reserva quadras: nas telas do cliente (busca,
        // horários, reserva) ele continua com o menu de proprietário.
        items: painel || proprietario ? _menuProprietario : _menuCliente,
        currentPath: state.uri.path,
        homePath: AppRoutes.quadras,
        onAbrirBusca: () => _abrirBusca(context),
        // As telas da lista de quadras têm os filtros no conteúdo: a busca do
        // topo só aparece quando eles saem de vista.
        buscaComecaOculta: _temRodapeFigma(state.uri.path),
        onNavegar: navegar,
        onSair: logado ? () => sair(context) : null,
        acoes: [
          if (!logado) ...[
            OutlinedButton(
              key: const Key('anunciar-topo'),
              onPressed: anunciar,
              style: _estiloBotaoTopo(context),
              child: const Text('Anunciar minha quadra'),
            ),
            botaoEntrar,
          ],
          if (proprietario && cadastro.concluido)
            OutlinedButton(
              key: const Key('gerenciar-quadras-topo'),
              onPressed: () => context.go(AppRoutes.proprietarioVisaoGeral),
              style: _estiloBotaoTopo(context),
              child: const Text('Gerenciar Quadras'),
            ),
          avatar,
        ],
        acoesCompactas: [
          if (!logado) botaoEntrar,
          avatar,
          const SizedBox(width: 8),
        ],
        // A versão aparece no rodapé de todas as páginas.
        mostrarVersao: false,
        child: child,
      ),
    );
  }

  return GoRouter(
    initialLocation: AppRoutes.inicio,
    refreshListenable: Listenable.merge([auth, jogador, cadastro]),
    redirect: (context, state) {
      final caminho = state.uri.path;
      // Entrar e se cadastrar são as duas telas públicas do proprietário.
      final entrando =
          caminho == AppRoutes.proprietarioEntrar ||
          caminho == AppRoutes.proprietarioCadastro;
      final areaRestrita = caminho.startsWith('/proprietario/') && !entrando;
      if (areaRestrita && !auth.logado) {
        return Uri(
          path: AppRoutes.proprietarioEntrar,
          queryParameters: {'de': caminho},
        ).toString();
      }
      if (entrando && auth.logado) return AppRoutes.proprietarioQuadras;
      return null;
    },
    errorBuilder: (context, state) =>
        const NotFoundPage(homePath: AppRoutes.inicio),
    routes: [
      // A lista de quadras é a porta de entrada do cliente.
      GoRoute(
        path: AppRoutes.inicio,
        redirect: (context, state) => AppRoutes.quadras,
      ),

      // ---- Área do cliente (não exige login) ----
      ShellRoute(
        // Reconstrói o cabeçalho quando a conta muda sem trocar de página
        // (por exemplo, ao salvar o nome em "Meu perfil").
        builder: (context, state, child) => ListenableBuilder(
          listenable: jogador,
          builder: (context, _) => estrutura(context, state, child),
        ),
        routes: [
          // As etapas da reserva abrem num painel ao lado da lista de quadras
          // (Figma), sem animação de troca de página.
          GoRoute(
            path: AppRoutes.quadras,
            pageBuilder: (context, state) => NoTransitionPage(
              child: ListaQuadrasPage(
                buscaInicial: state.uri.queryParameters['busca'] ?? '',
                localInicial: state.uri.queryParameters['local'] ?? '',
                dataInicial: AppRoutes.lerData(
                  state.uri.queryParameters['data'],
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.busca,
            pageBuilder: (context, state) => NoTransitionPage(
              child: ListaQuadrasPage(
                modoBusca: true,
                buscaInicial: state.uri.queryParameters['busca'] ?? '',
                localInicial: state.uri.queryParameters['local'] ?? '',
                dataInicial: AppRoutes.lerData(
                  state.uri.queryParameters['data'],
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.horarios,
            pageBuilder: (context, state) {
              final quadraId = state.pathParameters['quadraId']!;
              final query = state.uri.queryParameters;
              return NoTransitionPage(
                child: ListaQuadrasPage(
                  quadraSelecionada: quadraId,
                  painel: HorariosPage(
                    key: ValueKey(state.uri.toString()),
                    quadraId: quadraId,
                    dataInicial: AppRoutes.lerData(query['data']),
                    horaInicial: AppRoutes.lerHora(query['hora']),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.reserva,
            pageBuilder: (context, state) {
              final extra = state.extra;
              final horario = extra is HorarioEscolhido ? extra : null;
              return NoTransitionPage(
                child: ListaQuadrasPage(
                  quadraSelecionada: horario?.quadra.id,
                  painel: ReservaPage(horario: horario, jogador: jogador),
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.confirmacao,
            pageBuilder: (context, state) {
              final extra = state.extra;
              final reserva = extra is Reserva ? extra : null;
              return NoTransitionPage(
                child: ListaQuadrasPage(
                  quadraSelecionada: reserva?.horario.quadra.id,
                  painel: ConfirmacaoPage(reserva: reserva),
                ),
              );
            },
          ),
          // A antiga "Minhas reservas" virou parte do "Meu perfil".
          GoRoute(
            path: AppRoutes.minhasReservas,
            redirect: (context, state) => AppRoutes.perfil,
          ),
          // "Meu perfil" do jogador ou do proprietário; sem conta, volta à
          // lista de quadras.
          GoRoute(
            path: AppRoutes.perfil,
            redirect: (context, state) =>
                auth.logado || jogador.value != null ? null : AppRoutes.quadras,
            builder: (context, state) {
              if (auth.logado) {
                return PerfilProprietarioPage(
                  key: const ValueKey('perfil-proprietario'),
                  autenticacao: auth,
                );
              }
              final conta = jogador.value!;
              return MeuPerfilPage(
                key: ValueKey('perfil-${conta.telefone}'),
                nome: conta.nome,
                telefone: conta.telefone,
                onSalvarNome: (nome) =>
                    jogador.value = (nome: nome, telefone: conta.telefone),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.faleConosco,
            builder: (context, state) => const FaleConoscoPage(),
          ),
          GoRoute(
            path: AppRoutes.convite,
            builder: (context, state) => ConvitePage(
              codigo: state.pathParameters['codigo']!,
              // Depois de confirmar: o jogador acompanha os jogos no "Meu
              // perfil" (antiga "Minhas reservas").
              onEntrar: () => entrarJogador(context, depois: AppRoutes.perfil),
              onEntrarProprietario: () async {
                final entrou = await mostrarAcessoProprietario(context);
                if (entrou && context.mounted) {
                  context.go(AppRoutes.proprietarioQuadras);
                }
              },
            ),
          ),
          GoRoute(
            path: AppRoutes.proprietarioEntrar,
            builder: (context, state) =>
                EntrarPage(destino: state.uri.queryParameters['de']),
          ),
          GoRoute(
            path: AppRoutes.proprietarioCadastro,
            builder: (context, state) => const CadastroPage(),
          ),
        ],
      ),

      // ---- Área do proprietário (exige login; ver o redirect acima) ----
      ShellRoute(
        builder: (context, state, child) =>
            estrutura(context, state, child, painel: true),
        routes: [
          GoRoute(
            path: AppRoutes.proprietarioQuadras,
            builder: (context, state) => const PainelQuadrasPage(),
          ),
          // Endereço antigo da tela de abertura do anúncio (removida): leva ao
          // cadastro. Sem login, o redirect do roteador manda antes para o
          // login, que depois volta aqui e segue para o cadastro.
          GoRoute(
            path: AppRoutes.proprietarioAnunciar,
            redirect: (context, state) => AppRoutes.proprietarioQuadraNova,
          ),
          GoRoute(
            path: AppRoutes.proprietarioQuadraNova,
            builder: (context, state) => const AnunciarQuadraPage(),
          ),
          GoRoute(
            path: AppRoutes.proprietarioQuadraEditar,
            builder: (context, state) =>
                EditarQuadraPage(quadraId: state.pathParameters['quadraId']!),
          ),
          // Depois de "editar": só recebe os outros finais.
          GoRoute(
            path: AppRoutes.proprietarioQuadraResultado,
            builder: (context, state) => ResultadoQuadraPage(
              quadraId: state.pathParameters['quadraId']!,
              resultado: state.pathParameters['resultado']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.proprietarioVisaoGeral,
            builder: (context, state) => const VisaoGeralPage(),
          ),
          GoRoute(
            path: AppRoutes.proprietarioAgendamentos,
            builder: (context, state) => const AgendamentosPage(),
          ),
          GoRoute(
            path: AppRoutes.proprietarioAgendamento,
            builder: (context, state) {
              final extra = state.extra;
              return DetalhesAgendamentoPage(
                reservaId: state.pathParameters['reservaId']!,
                reserva: extra is Reserva ? extra : null,
              );
            },
          ),
          GoRoute(
            path: AppRoutes.proprietarioRelatorios,
            builder: (context, state) => const RelatorioPage(),
          ),
        ],
      ),
    ],
  );
}

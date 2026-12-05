import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/layout/menu_avatar.dart';
import '../../core/layout/responsive_scaffold.dart';
import '../../core/widgets/not_found_page.dart';
import '../../features/agendamento/data/agendamento_repositorio.dart';
import '../../features/agendamento/domain/reserva.dart';
import '../../features/agendamento/presentation/pages/confirmacao_page.dart';
import '../../features/agendamento/presentation/pages/convite_page.dart';
import '../../features/agendamento/presentation/pages/horarios_page.dart';
import '../../features/agendamento/presentation/pages/lista_quadras_page.dart';
import '../../features/agendamento/presentation/pages/minhas_reservas_page.dart';
import '../../features/agendamento/presentation/pages/reserva_page.dart';
import '../../features/agendamento/presentation/widgets/modal_busca.dart';
import '../../features/auth/data/autenticacao.dart';
import '../../features/auth/presentation/pages/cadastro_page.dart';
import '../../features/auth/presentation/pages/entrar_page.dart';
import '../../features/painel/presentation/pages/agendamentos_page.dart';
import '../../features/painel/presentation/pages/detalhes_agendamento_page.dart';
import '../../features/quadras/presentation/pages/anunciar_quadra_page.dart';
import '../../features/quadras/presentation/pages/disponibilidade_page.dart';
import '../../features/quadras/presentation/pages/editar_quadra_page.dart';
import '../../features/quadras/presentation/pages/inicio_anuncio_page.dart';
import '../../features/quadras/presentation/pages/painel_quadras_page.dart';
import '../../features/quadras/presentation/pages/resultado_quadra_page.dart';
import '../../features/relatorios/presentation/pages/relatorio_page.dart';
import '../../features/visao_geral/presentation/pages/visao_geral_page.dart';
import 'app_routes.dart';

const _menuCliente = [
  NavItem(label: 'Quadras', path: AppRoutes.quadras, icon: Icons.sports_tennis),
  NavItem(
    label: 'Minhas reservas',
    path: AppRoutes.minhasReservas,
    icon: Icons.confirmation_number_outlined,
  ),
  NavItem(
    label: 'Área do proprietário',
    path: AppRoutes.proprietarioEntrar,
    icon: Icons.storefront_outlined,
  ),
];

/// Menu do avatar do proprietário (Figma P01) e da gaveta no celular. Os
/// itens do Figma sem tela no app ("Meu perfil", "Meus jogos", "Fale
/// conosco") ficam de fora.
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
    label: 'Visão geral',
    path: AppRoutes.proprietarioVisaoGeral,
    icon: Icons.dashboard_outlined,
  ),
  NavItem(
    label: 'Anunciar minha quadra',
    path: AppRoutes.proprietarioAnunciar,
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
  context.go(AppRoutes.quadrasComBusca(busca.texto, data: busca.data));
}

ButtonStyle _estiloBotaoTopo(BuildContext context) => FilledButton.styleFrom(
  minimumSize: const Size(0, 40),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  textStyle: Theme.of(context).textTheme.labelLarge,
);

/// Páginas do cliente montadas sobre a lista de quadras (com o rodapé dela).
bool _temRodapeFigma(String caminho) =>
    caminho == AppRoutes.quadras ||
    caminho.startsWith('${AppRoutes.quadras}/') ||
    caminho == AppRoutes.reserva ||
    caminho == AppRoutes.confirmacao;

/// Cria o roteador do app. A área do proprietário só abre com login (T19):
/// sem login, qualquer rota de `/proprietario/` leva à tela de entrar e, depois
/// do login, volta para a página pedida.
GoRouter createAppRouter({Autenticacao? autenticacao}) {
  final auth = autenticacao ?? Autenticacao.atual;
  return GoRouter(
    initialLocation: AppRoutes.inicio,
    refreshListenable: auth,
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
        builder: (context, state, child) => ResponsiveScaffold(
          items: _menuCliente,
          currentPath: state.uri.path,
          homePath: AppRoutes.quadras,
          dicaBusca: 'Buscar quadras...',
          onAbrirBusca: () => _abrirBusca(context),
          // Figma: "Entrar" e "Criar conta" (do proprietário) no topo. Na
          // própria tela, o botão correspondente sairia repetido.
          acoes: [
            // No celular, Minhas reservas fica no menu lateral.
            TextButton(
              key: const Key('minhas-reservas-topo'),
              onPressed: () => context.go(AppRoutes.minhasReservas),
              child: const Text('Minhas reservas'),
            ),
            if (state.uri.path != AppRoutes.proprietarioEntrar)
              FilledButton(
                key: const Key('entrar-topo'),
                onPressed: () => context.go(AppRoutes.proprietarioEntrar),
                style: _estiloBotaoTopo(context),
                child: const Text('Entrar'),
              ),
            if (state.uri.path != AppRoutes.proprietarioCadastro)
              OutlinedButton(
                key: const Key('criar-conta-topo'),
                onPressed: () => context.go(AppRoutes.proprietarioCadastro),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge,
                ),
                child: const Text('Criar conta'),
              ),
          ],
          // A home e as etapas da reserva têm o rodapé do Figma, que já
          // mostra a versão.
          mostrarVersao: !_temRodapeFigma(state.uri.path),
          child: child,
        ),
        routes: [
          // As etapas da reserva abrem num painel ao lado da lista de quadras
          // (Figma), sem animação de troca de página.
          GoRoute(
            path: AppRoutes.quadras,
            pageBuilder: (context, state) => NoTransitionPage(
              child: ListaQuadrasPage(
                buscaInicial: state.uri.queryParameters['busca'] ?? '',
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
                  painel: ReservaPage(horario: horario),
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
          GoRoute(
            path: AppRoutes.minhasReservas,
            builder: (context, state) => const MinhasReservasPage(),
          ),
          GoRoute(
            path: AppRoutes.convite,
            builder: (context, state) =>
                ConvitePage(codigo: state.pathParameters['codigo']!),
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
        builder: (context, state, child) => ResponsiveScaffold(
          items: _menuProprietario,
          currentPath: state.uri.path,
          homePath: AppRoutes.proprietarioQuadras,
          onAbrirBusca: () => _abrirBusca(context),
          // Ao sair, o redirect leva de volta à tela de entrar.
          onSair: auth.sair,
          acoes: [
            TextButton(
              key: const Key('anunciar-topo'),
              onPressed: () => context.go(AppRoutes.proprietarioAnunciar),
              child: const Text('Anunciar minha quadra'),
            ),
            MenuAvatar(
              itens: _menuProprietario,
              nome: auth.nomeEspaco,
              email: auth.email,
              onSair: auth.sair,
            ),
          ],
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.proprietarioQuadras,
            builder: (context, state) => const PainelQuadrasPage(),
          ),
          GoRoute(
            path: AppRoutes.proprietarioAnunciar,
            builder: (context, state) => const InicioAnuncioPage(),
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
          GoRoute(
            path: AppRoutes.proprietarioQuadraHorarios,
            builder: (context, state) => DisponibilidadePage(
              quadraId: state.pathParameters['quadraId']!,
            ),
          ),
          // Depois de "editar" e "horarios": só recebe os outros finais.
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

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/layout/responsive_scaffold.dart';
import '../../core/widgets/not_found_page.dart';
import '../../core/widgets/placeholder_page.dart';
import 'app_routes.dart';

const _menuCliente = [
  NavItem(label: 'Quadras', path: AppRoutes.quadras, icon: Icons.sports_tennis),
  NavItem(
    label: 'Área do proprietário',
    path: AppRoutes.proprietarioEntrar,
    icon: Icons.storefront_outlined,
  ),
];

const _menuProprietario = [
  NavItem(
    label: 'Quadras',
    path: AppRoutes.proprietarioQuadras,
    icon: Icons.sports_tennis,
  ),
  NavItem(
    label: 'Agendamentos',
    path: AppRoutes.proprietarioAgendamentos,
    icon: Icons.event_note_outlined,
  ),
  NavItem(
    label: 'Relatórios',
    path: AppRoutes.proprietarioRelatorios,
    icon: Icons.bar_chart_outlined,
  ),
];

/// Cria o roteador do app. As telas abaixo são provisórias: cada task troca o
/// `PlaceholderPage` pela tela real (o ID da task aparece na própria tela).
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.inicio,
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
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.quadras,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Quadras', task: 'T25'),
          ),
          GoRoute(
            path: AppRoutes.horarios,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Horários livres', task: 'T26'),
          ),
          GoRoute(
            path: AppRoutes.reserva,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Reservar horário', task: 'T28'),
          ),
          GoRoute(
            path: AppRoutes.confirmacao,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Reserva confirmada', task: 'T30'),
          ),
          GoRoute(
            path: AppRoutes.proprietarioEntrar,
            builder: (context, state) => const PlaceholderPage(
              title: 'Entrar (proprietário)',
              task: 'login do proprietário',
            ),
          ),
        ],
      ),

      // ---- Área do proprietário ----
      // TODO(back-end): proteger estas rotas com `redirect` quando o login
      // existir (decisão #4 do grupo: go_router protege a área do proprietário).
      ShellRoute(
        builder: (context, state, child) => ResponsiveScaffold(
          items: _menuProprietario,
          currentPath: state.uri.path,
          homePath: AppRoutes.proprietarioQuadras,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.proprietarioQuadras,
            builder: (context, state) => const PlaceholderPage(
              title: 'Quadras do proprietário',
              task: 'T20 a T23',
            ),
          ),
          GoRoute(
            path: AppRoutes.proprietarioAgendamentos,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Agendamentos', task: 'T31'),
          ),
          GoRoute(
            path: AppRoutes.proprietarioRelatorios,
            builder: (context, state) =>
                const PlaceholderPage(title: 'Relatórios', task: 'T32'),
          ),
        ],
      ),
    ],
  );
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';

/// Busca uma quadra do proprietário pelo id e mostra [builder] com ela, ou
/// os estados de carregando, erro e "não encontrada".
class QuadraCarregada extends StatefulWidget {
  const QuadraCarregada({
    super.key,
    required this.quadraId,
    required this.builder,
  });

  final String quadraId;
  final Widget Function(BuildContext context, Quadra quadra) builder;

  @override
  State<QuadraCarregada> createState() => _QuadraCarregadaState();
}

class _QuadraCarregadaState extends State<QuadraCarregada> {
  late Future<Quadra?> _quadra = QuadrasRepositorio.atual.buscar(
    widget.quadraId,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Quadra?>(
      future: _quadra,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const PageBody(
            child: LoadingView(message: 'Carregando quadra...'),
          );
        }
        if (snapshot.hasError) {
          return PageBody(
            child: ErrorView(
              message: 'Não foi possível carregar a quadra.',
              onRetry: () => setState(
                () =>
                    _quadra = QuadrasRepositorio.atual.buscar(widget.quadraId),
              ),
            ),
          );
        }
        final quadra = snapshot.data;
        if (quadra == null) {
          return EmptyView(
            message: 'Quadra não encontrada.',
            icon: Icons.search_off,
            action: AppSecondaryButton(
              label: 'Voltar às minhas quadras',
              onPressed: () => context.go(AppRoutes.proprietarioQuadras),
            ),
          );
        }
        return widget.builder(context, quadra);
      },
    );
  }
}

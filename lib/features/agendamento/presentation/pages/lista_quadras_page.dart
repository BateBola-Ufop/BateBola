import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/dados_simulados.dart';
import '../widgets/quadra_card.dart';

/// Porta de entrada do cliente: lista as quadras ativas.
class ListaQuadrasPage extends StatelessWidget {
  const ListaQuadrasPage({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(back-end): buscar as quadras ativas no repositório.
    final quadras = DadosSimulados.quadrasAtivas();

    if (quadras.isEmpty) {
      return const EmptyView(message: 'Nenhuma quadra disponível no momento');
    }

    final text = Theme.of(context).textTheme;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reserve uma quadra de tênis',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Escolha uma quadra e um horário. Não precisa criar conta.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final quadra in quadras)
            QuadraCard(
              quadra: quadra,
              onVerHorarios: () =>
                  context.go(AppRoutes.horariosDaQuadra(quadra.id)),
            ),
        ],
      ),
    );
  }
}

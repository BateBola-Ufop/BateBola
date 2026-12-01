import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/dados_simulados.dart';
import '../widgets/quadra_card.dart';

/// Porta de entrada do cliente: lista as quadras ativas, com nome e descrição.
class ListaQuadrasPage extends StatefulWidget {
  const ListaQuadrasPage({super.key});

  @override
  State<ListaQuadrasPage> createState() => _ListaQuadrasPageState();
}

class _ListaQuadrasPageState extends State<ListaQuadrasPage> {
  late Future<List<Quadra>> _quadras;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    // TODO(back-end): ler as quadras no Supabase. A policy pública já devolve só
    // as ativas e não removidas (docs/db/schema_bate_bola.md, seção 5).
    _quadras = DadosSimulados.buscarQuadrasAtivas();
  }

  @override
  Widget build(BuildContext context) {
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
          FutureBuilder<List<Quadra>>(
            future: _quadras,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando quadras...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar as quadras.',
                  onRetry: () => setState(_carregar),
                );
              }

              final quadras = snapshot.data ?? const <Quadra>[];
              if (quadras.isEmpty) {
                return const EmptyView(
                  message: 'Nenhuma quadra disponível no momento',
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final quadra in quadras)
                    QuadraCard(
                      quadra: quadra,
                      onVerHorarios: () =>
                          context.go(AppRoutes.horariosDaQuadra(quadra.id)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

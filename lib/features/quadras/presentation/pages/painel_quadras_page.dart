import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/quadra_painel_item.dart';

/// Painel do proprietário: lista todas as quadras, ativas ou não (T20).
class PainelQuadrasPage extends StatefulWidget {
  const PainelQuadrasPage({super.key});

  @override
  State<PainelQuadrasPage> createState() => _PainelQuadrasPageState();
}

class _PainelQuadrasPageState extends State<PainelQuadrasPage> {
  late Future<List<Quadra>> _quadras;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    _quadras = QuadrasRepositorio.atual.todas();
  }

  Future<void> _alterarSituacao(String quadraId, bool ativa) async {
    try {
      await QuadrasRepositorio.atual.alterarSituacao(
        id: quadraId,
        ativa: ativa,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível alterar a quadra. Tente de novo.'),
        ),
      );
    }
    if (!mounted) return;
    setState(_carregar);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quadras',
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(
                width: 180,
                child: AppPrimaryButton(
                  key: const ValueKey('nova-quadra'),
                  label: 'Nova quadra',
                  onPressed: () => context.go(AppRoutes.proprietarioQuadraNova),
                ),
              ),
            ],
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
                  message: 'Nenhuma quadra cadastrada ainda.',
                );
              }
              return Column(
                children: [
                  for (final quadra in quadras)
                    QuadraPainelItem(
                      quadra: quadra,
                      onEditar: () =>
                          context.go(AppRoutes.editarQuadra(quadra.id)),
                      onAlterarSituacao: () =>
                          _alterarSituacao(quadra.id, !quadra.ativa),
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

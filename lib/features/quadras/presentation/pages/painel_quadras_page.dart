import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/data/dados_simulados.dart';
import '../widgets/quadra_painel_item.dart';

/// Painel do proprietário: lista todas as quadras, ativas ou não (T20).
class PainelQuadrasPage extends StatefulWidget {
  const PainelQuadrasPage({super.key});

  @override
  State<PainelQuadrasPage> createState() => _PainelQuadrasPageState();
}

class _PainelQuadrasPageState extends State<PainelQuadrasPage> {
  void _alterarSituacao(String quadraId, bool ativa) {
    setState(() {
      DadosSimulados.alterarSituacao(id: quadraId, ativa: ativa);
    });
  }

  @override
  Widget build(BuildContext context) {
    // TODO(back-end): buscar as quadras do proprietário no repositório.
    final quadras = DadosSimulados.todasQuadras();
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
          if (quadras.isEmpty)
            const EmptyView(message: 'Nenhuma quadra cadastrada ainda.')
          else
            for (final quadra in quadras)
              QuadraPainelItem(
                quadra: quadra,
                onEditar: () => context.go(AppRoutes.editarQuadra(quadra.id)),
                onAlterarSituacao: () =>
                    _alterarSituacao(quadra.id, !quadra.ativa),
              ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../domain/quadra.dart';
import 'editor_janelas.dart';

/// Cartão de uma quadra em "Minhas quadras" (Figma P09): foto, situação,
/// nome, descrição, horário de funcionamento e as ações.
class CartaoMinhaQuadra extends StatelessWidget {
  const CartaoMinhaQuadra({
    super.key,
    required this.quadra,
    required this.onEditar,
    required this.onHorarios,
    required this.onAlterarSituacao,
    required this.onExcluir,
  });

  final Quadra quadra;
  final VoidCallback onEditar;
  final VoidCallback onHorarios;
  final VoidCallback onAlterarSituacao;
  final VoidCallback onExcluir;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final apoio = text.bodyMedium?.copyWith(color: AppColors.textSecondary);

    return CartaoContorno(
      key: ValueKey('cartao-quadra-${quadra.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: AspectRatio(
              aspectRatio: 486 / 236,
              child: Opacity(
                opacity: quadra.ativa ? 1 : 0.5,
                child: FotoDaQuadra(url: quadra.fotoUrl),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          EtiquetaSituacao(
            texto: quadra.ativa ? 'Publicada' : 'Desativada',
            ativa: quadra.ativa,
          ),
          const SizedBox(height: AppSpacing.smd),
          Text(quadra.nome, style: text.headlineMedium),
          if (quadra.descricao.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              quadra.descricao,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: apoio,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(resumoFuncionamento(janelasDaQuadra(quadra)), style: apoio),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                key: ValueKey('editar-quadra-${quadra.id}'),
                style: estiloContornoCompacto,
                onPressed: onEditar,
                child: const Text('Editar'),
              ),
              OutlinedButton(
                key: ValueKey('horarios-quadra-${quadra.id}'),
                style: estiloContornoCompacto,
                onPressed: onHorarios,
                child: const Text('Horários'),
              ),
              TextButton(
                key: ValueKey('alterar-situacao-quadra-${quadra.id}'),
                onPressed: onAlterarSituacao,
                child: Text(quadra.ativa ? 'Desativar' : 'Ativar'),
              ),
              TextButton(
                key: ValueKey('remover-quadra-${quadra.id}'),
                onPressed: onExcluir,
                child: const Text('Remover'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

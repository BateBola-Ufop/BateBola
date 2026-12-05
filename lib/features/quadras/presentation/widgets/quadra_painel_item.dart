import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../domain/quadra.dart';

/// Linha de uma quadra no painel do proprietário: foto, nome, descrição,
/// situação (ativa ou inativa) (T20) e ação para ativar/desativar (T22).
class QuadraPainelItem extends StatelessWidget {
  const QuadraPainelItem({
    super.key,
    required this.quadra,
    required this.onEditar,
    required this.onAlterarSituacao,
  });

  final Quadra quadra;
  final VoidCallback onEditar;
  final VoidCallback onAlterarSituacao;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: SizedBox(
              width: 80,
              height: 58,
              child: FotoDaQuadra(url: quadra.fotoUrl),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      quadra.nome,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _SituacaoChip(ativa: quadra.ativa),
                  ],
                ),
                if (quadra.descricao.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(quadra.descricao, style: text.bodyMedium),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 136,
            child: AppSecondaryButton(
              key: ValueKey('editar-quadra-${quadra.id}'),
              label: 'Editar',
              onPressed: onEditar,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 136,
            child: AppSecondaryButton(
              key: ValueKey('alterar-situacao-quadra-${quadra.id}'),
              label: quadra.ativa ? 'Desativar' : 'Ativar',
              onPressed: onAlterarSituacao,
            ),
          ),
        ],
      ),
    );
  }
}

class _SituacaoChip extends StatelessWidget {
  const _SituacaoChip({required this.ativa});

  final bool ativa;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: ativa
            ? AppColors.primary.withValues(alpha: 0.12)
            : AppColors.border,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Text(
        ativa ? 'Ativa' : 'Inativa',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ativa ? AppColors.primary : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

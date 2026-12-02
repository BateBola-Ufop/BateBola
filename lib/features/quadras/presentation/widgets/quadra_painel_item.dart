import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../domain/quadra.dart';

/// Linha de uma quadra no painel do proprietário: nome, descrição e
/// situação (ativa ou inativa) (T20).
class QuadraPainelItem extends StatelessWidget {
  const QuadraPainelItem({
    super.key,
    required this.quadra,
    required this.onEditar,
  });

  final Quadra quadra;
  final VoidCallback onEditar;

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
                const SizedBox(height: AppSpacing.xs),
                Text(quadra.descricao, style: text.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 120,
            child: AppSecondaryButton(
              key: ValueKey('editar-quadra-${quadra.id}'),
              label: 'Editar',
              onPressed: onEditar,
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

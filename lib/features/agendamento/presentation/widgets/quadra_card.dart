import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../quadras/domain/quadra.dart';

/// Cartão de uma quadra na lista do cliente.
class QuadraCard extends StatelessWidget {
  const QuadraCard({
    super.key,
    required this.quadra,
    required this.onVerHorarios,
  });

  final Quadra quadra;
  final VoidCallback onVerHorarios;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quadra.nome,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (quadra.descricao.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(quadra.descricao, style: text.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: 200,
            child: AppPrimaryButton(
              key: ValueKey('ver-horarios-${quadra.id}'),
              label: 'Ver horários',
              onPressed: onVerHorarios,
            ),
          ),
        ],
      ),
    );
  }
}

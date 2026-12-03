import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/reserva.dart';

/// Resumo do horário escolhido (quadra, data e hora).
class ResumoHorario extends StatelessWidget {
  const ResumoHorario({super.key, required this.horario});

  final HorarioEscolhido horario;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            horario.quadra.nome,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Data: ${Formatters.date(horario.data)}'),
          Text('Horário: ${horario.rotulo}'),
        ],
      ),
    );
  }
}

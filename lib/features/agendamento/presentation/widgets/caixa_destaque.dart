import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../domain/reserva.dart';

/// Data e hora do horário, por exemplo "Sábado, 5 de dezembro · 12h–13h".
String textoHorario(HorarioEscolhido horario) =>
    '${Datas.diaPorExtenso(horario.data)} · ${Datas.faixaHoras(horario.hora)}';

/// Caixa azul-clara do Figma ("Seu horário", "Responsável").
class CaixaDestaque extends StatelessWidget {
  const CaixaDestaque({super.key, required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: text.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(texto, style: text.bodyMedium),
        ],
      ),
    );
  }
}

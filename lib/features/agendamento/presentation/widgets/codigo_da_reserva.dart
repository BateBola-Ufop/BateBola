import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Código da reserva em destaque, com botão de copiar (Minhas reservas).
class CodigoDaReserva extends StatelessWidget {
  const CodigoDaReserva({super.key, required this.codigo});

  final String codigo;

  Future<void> _copiar(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: codigo));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Código copiado')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Código da reserva', style: text.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                SelectableText(
                  codigo,
                  key: const Key('codigo-reserva'),
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('copiar-codigo'),
            tooltip: 'Copiar código',
            icon: const Icon(Icons.copy),
            onPressed: () => _copiar(context),
          ),
        ],
      ),
    );
  }
}

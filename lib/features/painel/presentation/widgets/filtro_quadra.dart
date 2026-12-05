import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../quadras/domain/quadra.dart';

/// Campo "Quadra" dos filtros do proprietário: "Todas as quadras" ou uma
/// delas (`null` = todas).
class FiltroQuadra extends StatelessWidget {
  const FiltroQuadra({
    super.key,
    required this.quadras,
    required this.valor,
    required this.onChanged,
  });

  final Future<List<Quadra>> quadras;
  final String? valor;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Quadra>>(
      future: quadras,
      builder: (context, snapshot) {
        final lista = snapshot.data ?? const <Quadra>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quadra',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String?>(
              key: const Key('filtro-quadra'),
              initialValue: lista.any((q) => q.id == valor) ? valor : null,
              isExpanded: true,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Todas as quadras'),
                ),
                for (final quadra in lista)
                  DropdownMenuItem(value: quadra.id, child: Text(quadra.nome)),
              ],
              onChanged: onChanged,
            ),
          ],
        );
      },
    );
  }
}

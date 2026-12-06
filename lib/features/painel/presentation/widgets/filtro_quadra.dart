import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../quadras/domain/quadra.dart';
import 'seletor_pesquisavel.dart';

/// Campo "Quadra" dos filtros do proprietário: "Todas as quadras" ou uma
/// delas (`null` = todas).
class FiltroQuadra extends StatelessWidget {
  const FiltroQuadra({
    super.key,
    required this.quadras,
    required this.valor,
    required this.onChanged,
    this.pesquisavel = false,
  });

  final Future<List<Quadra>> quadras;
  final String? valor;
  final ValueChanged<String?> onChanged;

  /// Variante com busca por nome dentro do dropdown (Figma "Input w select";
  /// usada em Agendamentos). Relatórios e Visão geral usam o dropdown simples.
  final bool pesquisavel;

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
            if (pesquisavel)
              SeletorPesquisavel<String?>(
                key: const Key('filtro-quadra'),
                opcoes: [
                  const OpcaoSeletor(null, 'Todas as quadras'),
                  for (final quadra in lista)
                    OpcaoSeletor(quadra.id, quadra.nome),
                ],
                valor: lista.any((q) => q.id == valor) ? valor : null,
                semResultado: 'Nenhuma quadra encontrada',
                onChanged: onChanged,
              )
            else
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
                    DropdownMenuItem(
                      value: quadra.id,
                      child: Text(quadra.nome),
                    ),
                ],
                onChanged: onChanged,
              ),
          ],
        );
      },
    );
  }
}

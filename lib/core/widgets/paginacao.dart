import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Paginação do Figma: setas e números, com a página atual em azul. Usada na
/// busca de quadras e no relatório de locações.
///
/// [pagina] começa em 0; na tela os números começam em 1.
class Paginacao extends StatelessWidget {
  const Paginacao({
    super.key,
    required this.pagina,
    required this.total,
    required this.onPagina,
  });

  final int pagina;
  final int total;
  final ValueChanged<int> onPagina;

  /// Páginas mostradas: primeira, última e vizinhas da atual; `null` = "...".
  List<int?> _itens() {
    final itens = <int?>[];
    for (var i = 0; i < total; i++) {
      final perto = (i - pagina).abs() <= 1;
      if (i == 0 || i == total - 1 || perto) {
        itens.add(i);
      } else if (itens.isNotEmpty && itens.last != null) {
        itens.add(null);
      }
    }
    return itens;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        IconButton(
          key: const Key('pagina-anterior'),
          tooltip: 'Página anterior',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.keyboard_arrow_left),
          onPressed: pagina > 0 ? () => onPagina(pagina - 1) : null,
        ),
        for (final i in _itens())
          if (i == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('...', style: text),
            )
          else
            Material(
              color: i == pagina ? AppColors.primary : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                side: i == pagina
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                key: ValueKey('pagina:${i + 1}'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                onTap: () => onPagina(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: text?.copyWith(
                      color: i == pagina
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontWeight: i == pagina
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
        IconButton(
          key: const Key('pagina-seguinte'),
          tooltip: 'Próxima página',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.keyboard_arrow_right),
          onPressed: pagina < total - 1 ? () => onPagina(pagina + 1) : null,
        ),
      ],
    );
  }
}

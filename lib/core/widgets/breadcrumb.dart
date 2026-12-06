import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Um item do [Breadcrumb]. Com [onTap], vira link; o último item é a página
/// atual e nunca é link.
class ItemBreadcrumb {
  const ItemBreadcrumb(this.rotulo, {this.onTap});

  final String rotulo;
  final VoidCallback? onTap;
}

/// Breadcrumb padrão da plataforma (Figma "Breadcrumbs / Default"): itens
/// anteriores em cinza, separados por "›", e a página atual em negrito.
class Breadcrumb extends StatelessWidget {
  const Breadcrumb({super.key, required this.itens}) : assert(itens.length > 0);

  final List<ItemBreadcrumb> itens;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    final anterior = base?.copyWith(color: AppColors.textSecondary);
    final atual = base?.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    );

    return Semantics(
      container: true,
      label: 'Você está em',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (var i = 0; i < itens.length; i++) ...[
            if (i > 0) ExcludeSemantics(child: Text('›', style: anterior)),
            if (i == itens.length - 1)
              Text(
                itens[i].rotulo,
                key: const Key('breadcrumb-atual'),
                style: atual,
              )
            else if (itens[i].onTap case final onTap?)
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Semantics(
                  link: true,
                  child: GestureDetector(
                    key: ValueKey('breadcrumb-$i'),
                    onTap: onTap,
                    child: Text(itens[i].rotulo, style: anterior),
                  ),
                ),
              )
            else
              Text(itens[i].rotulo, style: anterior),
          ],
        ],
      ),
    );
  }
}

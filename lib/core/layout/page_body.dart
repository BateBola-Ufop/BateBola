import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../widgets/app_footer.dart';
import 'breakpoints.dart';

/// Corpo padrão de toda tela: rolagem, largura máxima e margens que
/// acompanham o tamanho da janela.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.footer});

  final Widget child;

  /// Rodapé em largura total, depois do conteúdo (rola junto). Sem informar,
  /// é o rodapé do site ([AppFooter]).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= Breakpoints.desktop
            ? AppSpacing.xl
            : AppSpacing.md;

        final conteudo = Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Breakpoints.contentMaxWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: AppSpacing.lg,
              ),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        );

        // Em páginas curtas, o rodapé desce até o fim da janela.
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                conteudo,
                Column(
                  children: [
                    const SizedBox(height: AppSpacing.xxl),
                    footer ?? const AppFooter(),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

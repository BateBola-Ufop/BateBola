import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'breakpoints.dart';

/// Corpo padrão de toda tela: rolagem, largura máxima e margens que
/// acompanham o tamanho da janela.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.footer});

  final Widget child;

  /// Rodapé opcional, em largura total, depois do conteúdo (rola junto).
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

        return SingleChildScrollView(
          child: footer == null
              ? conteudo
              : Column(
                  children: [
                    conteudo,
                    const SizedBox(height: AppSpacing.xxl),
                    footer!,
                  ],
                ),
        );
      },
    );
  }
}

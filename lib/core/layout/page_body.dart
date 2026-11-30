import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'breakpoints.dart';

/// Corpo padrão de toda tela: rolagem, largura máxima e margens que
/// acompanham o tamanho da janela.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= Breakpoints.desktop
            ? AppSpacing.xl
            : AppSpacing.md;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Breakpoints.contentMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: AppSpacing.lg,
              ),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        );
      },
    );
  }
}

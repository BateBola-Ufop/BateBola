import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'animacao_modal.dart';

/// Janela do Figma ("Modal Sheet"): título, subtítulo, botão de fechar,
/// conteúdo e, embaixo, um botão de texto e um botão principal lado a lado.
///
/// Devolve `true` se a pessoa tocar no botão principal.
Future<bool> mostrarModalSheet(
  BuildContext context, {
  required String titulo,
  String? subtitulo,
  required Widget conteudo,
  required String rotuloPrincipal,
  String rotuloSecundario = 'Fechar',
}) async {
  final escolha = await mostrarModalAnimado<bool>(
    context,
    builder: (context) => AppModalSheet(
      titulo: titulo,
      subtitulo: subtitulo,
      rotuloPrincipal: rotuloPrincipal,
      rotuloSecundario: rotuloSecundario,
      child: conteudo,
    ),
  );
  return escolha ?? false;
}

class AppModalSheet extends StatelessWidget {
  const AppModalSheet({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.child,
    required this.rotuloPrincipal,
    this.rotuloSecundario = 'Fechar',
  });

  final String titulo;
  final String? subtitulo;
  final Widget child;
  final String rotuloPrincipal;
  final String rotuloSecundario;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final subtitulo = this.subtitulo;
    final botao = FilledButton.styleFrom(minimumSize: const Size(0, 44));

    return Dialog(
      key: const Key('modal-sheet'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 617),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(titulo, style: text.titleLarge)),
                  IconButton(
                    key: const Key('modal-fechar'),
                    tooltip: 'Fechar',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 20),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              if (subtitulo != null)
                Text(
                  subtitulo,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Flexible(child: SingleChildScrollView(child: child)),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(rotuloSecundario),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      key: const Key('modal-principal'),
                      style: botao,
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(rotuloPrincipal),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

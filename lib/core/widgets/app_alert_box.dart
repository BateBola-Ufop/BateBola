import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'animacao_modal.dart';

/// Aviso centralizado do Figma ("Alert Box"): ícone num círculo, título,
/// mensagem, botão principal e um botão de texto para fechar.
///
/// Devolve `true` se a pessoa tocar no botão principal.
Future<bool> mostrarAlerta(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String rotuloPrincipal,
  IconData icone = Icons.info_outline,
  bool erro = false,
  String rotuloFechar = 'Fechar',
}) async {
  final escolha = await mostrarModalAnimado<bool>(
    context,
    builder: (context) => AppAlertBox(
      titulo: titulo,
      mensagem: mensagem,
      rotuloPrincipal: rotuloPrincipal,
      icone: icone,
      erro: erro,
      rotuloFechar: rotuloFechar,
    ),
  );
  return escolha ?? false;
}

class AppAlertBox extends StatelessWidget {
  const AppAlertBox({
    super.key,
    required this.titulo,
    required this.mensagem,
    required this.rotuloPrincipal,
    this.icone = Icons.info_outline,
    this.erro = false,
    this.rotuloFechar = 'Fechar',
  });

  final String titulo;
  final String mensagem;
  final String rotuloPrincipal;
  final IconData icone;

  /// Usa o vermelho de erro no ícone, em vez do azul.
  final bool erro;
  final String rotuloFechar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Dialog(
      key: const Key('alerta'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 436),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: erro
                        ? AppColors.dangerLight
                        : AppColors.primaryLight,
                  ),
                  child: Icon(
                    icone,
                    color: erro ? AppColors.danger : AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(titulo, textAlign: TextAlign.center, style: text.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('alerta-principal'),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(rotuloPrincipal),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                key: const Key('alerta-fechar'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(rotuloFechar),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

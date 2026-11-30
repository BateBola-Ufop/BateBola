import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_buttons.dart';

/// Estado de carregamento.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Carregando...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _StateMessage(
      leading: const CircularProgressIndicator(),
      message: message,
    );
  }
}

/// Estado de erro, com botão opcional para tentar de novo.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.message = 'Não foi possível carregar. Tente novamente.',
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _StateMessage(
      leading: const Icon(
        Icons.error_outline,
        size: 48,
        color: AppColors.required,
      ),
      message: message,
      action: onRetry == null
          ? null
          : AppSecondaryButton(label: 'Tentar novamente', onPressed: onRetry),
    );
  }
}

/// Estado vazio (nenhum resultado).
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.message = 'Nada por aqui ainda.',
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return _StateMessage(
      leading: Icon(icon, size: 48, color: AppColors.textSecondary),
      message: message,
      action: action,
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.leading,
    required this.message,
    this.action,
  });

  final Widget leading;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.lg),
                SizedBox(width: 240, child: action),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

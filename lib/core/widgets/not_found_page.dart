import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/page_body.dart';
import '../theme/app_spacing.dart';

/// Mostrada quando o endereço acessado não existe.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key, required this.homePath});

  final String homePath;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Página não encontrada',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('O endereço acessado não existe.', style: text.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => context.go(homePath),
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    );
  }
}

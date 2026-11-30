import 'package:material_ui/material_ui.dart';

import '../layout/page_body.dart';
import '../theme/app_spacing.dart';

/// Tela provisória das rotas que ainda serão desenvolvidas. Mostra o ID da
/// task responsável, para a equipe saber o que falta.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title, required this.task});

  final String title;
  final String task;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Em construção ($task).', style: text.bodyLarge),
        ],
      ),
    );
  }
}

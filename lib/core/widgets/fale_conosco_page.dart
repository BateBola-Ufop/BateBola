import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../layout/page_body.dart';
import '../theme/app_spacing.dart';
import 'app_toast.dart';

class FaleConoscoPage extends StatelessWidget {
  const FaleConoscoPage({super.key});

  Future<void> _abrirCanal(BuildContext context) async {
    final canal = Uri.https('github.com', '/BateBola-Ufop/BateBola/issues');
    if (await launchUrl(canal) || !context.mounted) return;
    mostrarToast(
      context,
      tipo: TipoToast.erro,
      titulo: 'Canal indisponível',
      mensagem: 'Não foi possível abrir o canal do projeto.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fale conosco', style: texto.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Para relatar um problema ou sugerir uma melhoria, acesse o canal público do projeto.',
            style: texto.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => _abrirCanal(context),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Abrir canal do projeto'),
          ),
        ],
      ),
    );
  }
}

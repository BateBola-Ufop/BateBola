import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../versao.dart';
import 'quadra_ilustracao.dart';

/// Rodapé das páginas públicas: fundo azul-marinho com a quadra de saibro e a
/// bolinha (Figma), e a versão publicada.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.navy,
      child: Column(
        children: [
          const SizedBox(
            height: 260,
            child: QuadraIlustracao(
              piso: AppColors.clay,
              borda: Color(0xFF0B3365),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              rotuloVersao(),
              key: const Key('rodape-versao'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

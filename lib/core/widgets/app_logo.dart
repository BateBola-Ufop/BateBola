import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Logo do BateBola: duas bolinhas de tênis com "Bate" e "Bola" (Figma).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 46, this.bolaInclinada = false});

  /// Diâmetro de cada bolinha.
  final double size;
  final bool bolaInclinada;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.logo.copyWith(fontSize: size * 0.33);

    Widget bola(String texto) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.ball,
        shape: BoxShape.circle,
      ),
      child: Text(texto, style: style),
    );

    return Semantics(
      label: 'BateBola',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          bola('Bate'),
          Transform.translate(
            offset: Offset(-size * 0.04, 0),
            child: bolaInclinada
                ? Transform.rotate(angle: 0.261799, child: bola('Bola'))
                : bola('Bola'),
          ),
        ],
      ),
    );
  }
}

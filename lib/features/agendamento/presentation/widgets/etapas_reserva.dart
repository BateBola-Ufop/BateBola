import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Caminho das etapas no topo do painel (Figma: "Quadra e horário /
/// Responsável / Resumo"). As etapas anteriores são links; a atual fica em
/// negrito.
class EtapasReserva extends StatelessWidget {
  const EtapasReserva({super.key, required this.etapas});

  /// Rótulo de cada etapa e a ação ao tocar (`null` na etapa atual).
  final List<(String, VoidCallback?)> etapas;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodySmall;

    return Semantics(
      container: true,
      label: 'Etapas da reserva',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < etapas.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  '/',
                  style: estilo?.copyWith(color: AppColors.textHint),
                ),
              ),
            _Etapa(rotulo: etapas[i].$1, onTap: etapas[i].$2, estilo: estilo),
          ],
        ],
      ),
    );
  }
}

class _Etapa extends StatelessWidget {
  const _Etapa({required this.rotulo, required this.onTap, this.estilo});

  final String rotulo;
  final VoidCallback? onTap;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final atual = onTap == null;
    final texto = Text(
      rotulo,
      style: estilo?.copyWith(
        color: atual ? AppColors.textPrimary : AppColors.textSecondary,
        fontWeight: atual ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    if (atual) return texto;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.xs),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: texto,
      ),
    );
  }
}

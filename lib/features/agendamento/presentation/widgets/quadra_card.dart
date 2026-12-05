import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/quadra_ilustracao.dart';
import '../../../quadras/domain/quadra.dart';

/// Foto de capa dos cartões (a mesma do Figma para todas as quadras, já que a
/// quadra ainda não tem foto própria no banco).
const capaQuadra = 'assets/images/capa-quadra.jpg';

/// Copia o link da quadra e avisa com um snackbar (botão de compartilhar).
Future<void> copiarLinkQuadra(BuildContext context, String link) async {
  await Clipboard.setData(ClipboardData(text: link));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Link da quadra copiado')));
}

/// Link público dos horários da quadra, para compartilhar.
String linkDaQuadra(String quadraId) =>
    AppRoutes.linkPublico(AppRoutes.horariosDaQuadra(quadraId));

/// Cartão de uma quadra na lista do cliente (Figma: capa, nome, descrição,
/// compartilhar e rodapé com informação da reserva). Tocar abre os horários.
class QuadraCard extends StatelessWidget {
  const QuadraCard({
    super.key,
    required this.quadra,
    required this.onVerHorarios,
    this.linkCompartilhar,
    this.selecionada = false,
  });

  final Quadra quadra;
  final VoidCallback onVerHorarios;

  /// Link copiado pelo botão de compartilhar; sem link, o botão não aparece.
  final String? linkCompartilhar;

  /// Marca o cartão da quadra aberta no painel ao lado.
  final bool selecionada;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Material(
      color: AppColors.background.withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: selecionada
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('ver-horarios-${quadra.id}'),
        onTap: onVerHorarios,
        child: Semantics(
          button: true,
          label: 'Ver horários da ${quadra.nome}',
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  child: AspectRatio(
                    aspectRatio: 278 / 200,
                    child: Image.asset(
                      capaQuadra,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      // Sem a imagem (ex.: falha ao carregar), mostra a quadra
                      // desenhada.
                      errorBuilder: (_, _, _) =>
                          const QuadraIlustracao(fundo: AppColors.primaryLight),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(quadra.nome, style: text.titleLarge),
                          if (quadra.nomeEspaco.isNotEmpty)
                            Text(
                              quadra.nomeEspaco,
                              key: ValueKey('espaco-${quadra.id}'),
                              style: text.bodySmall,
                            ),
                          if (quadra.descricao.isNotEmpty)
                            Text(quadra.descricao, style: text.bodyLarge),
                        ],
                      ),
                    ),
                    if (linkCompartilhar != null)
                      IconButton(
                        key: ValueKey('compartilhar:${quadra.id}'),
                        tooltip: 'Copiar link da quadra',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.share_outlined, size: 20),
                        color: AppColors.textSecondary,
                        onPressed: () =>
                            copiarLinkQuadra(context, linkCompartilhar!),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 18,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Horários de 1 hora',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textHint,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

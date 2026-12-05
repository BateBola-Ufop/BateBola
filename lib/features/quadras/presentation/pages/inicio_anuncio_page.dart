import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/painel_widgets.dart';
import 'anunciar_quadra_page.dart';

/// Texto grande das telas de abertura do proprietário (42/700).
TextStyle? estiloChamada(BuildContext context) {
  final estreita = MediaQuery.sizeOf(context).width < 600;
  return Theme.of(context).textTheme.headlineLarge
      ?.copyWith(fontSize: estreita ? 32 : 42, height: 1.3);
}

/// "Anunciar minha quadra — início" (Figma P02): convite para começar o
/// anúncio, com a prévia de como a quadra aparece.
class InicioAnuncioPage extends StatelessWidget {
  const InicioAnuncioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    final chamada = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sua quadra. Mais jogos.', style: estiloChamada(context)),
        const SizedBox(height: AppSpacing.lg),
        Text('Anuncie sua quadra no BateBola', style: text.headlineMedium),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Conte como é o seu espaço, escolha os horários disponíveis e '
          'revise tudo antes de publicar.',
          style: text.bodyLarge?.copyWith(
            fontSize: 18,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const CaixaInfo(
          titulo: 'Tudo no seu perfil',
          texto: 'Acompanhe suas quadras e reservas pelo menu do avatar.',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          key: const Key('comecar-anuncio'),
          style: estiloPrincipalCompacto,
          onPressed: () => context.go(AppRoutes.proprietarioQuadraNova),
          child: const Text('Começar anúncio'),
        ),
      ],
    );

    final previa = CartaoContorno(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: const AspectRatio(
              aspectRatio: 390 / 258,
              child: FotoDaQuadra(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Um novo lugar para jogar', style: text.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Sua quadra aparece aqui depois de publicada.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xl),
          DuasColunas(
            esquerda: chamada,
            direita: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: previa,
              ),
            ),
            espaco: AppSpacing.xxl,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: () => context.go(AppRoutes.proprietarioQuadras),
                child: const Text('Voltar às minhas quadras'),
              ),
              Text(
                [for (final etapa in EtapaAnuncio.values) etapa.titulo]
                    .join(' · '),
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

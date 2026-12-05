import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Peças repetidas nas telas do proprietário (Figma, seção "Proprietário").

/// Botão preenchido do tamanho do texto (os do tema ocupam a largura toda).
final estiloPrincipalCompacto = FilledButton.styleFrom(
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
);

/// Botão de contorno do tamanho do texto, com a mesma altura do principal.
final estiloContornoMedio = OutlinedButton.styleFrom(
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
);

/// Título grande da página (34/700) e o subtítulo embaixo.
class TituloPagina extends StatelessWidget {
  const TituloPagina({super.key, required this.titulo, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final estreita = MediaQuery.sizeOf(context).width < 600;
    final subtitulo = this.subtitulo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: estreita ? text.headlineMedium : text.headlineLarge,
        ),
        if (subtitulo != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitulo,
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Caixa azul-clara com título em azul e um texto de apoio (Figma: "Tudo no
/// seu perfil", "Facilite a chegada"). Com [erro], fica vermelha.
class CaixaInfo extends StatelessWidget {
  const CaixaInfo({
    super.key,
    required this.titulo,
    this.texto,
    this.erro = false,
    this.acao,
  });

  final String titulo;
  final String? texto;
  final bool erro;

  /// Botão opcional embaixo do texto.
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final texto = this.texto;
    final acao = this.acao;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: erro ? AppColors.dangerLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: text.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: erro ? AppColors.danger : AppColors.primary,
            ),
          ),
          if (texto != null) ...[
            const SizedBox(height: AppSpacing.smd),
            Text(texto, style: text.bodyMedium),
          ],
          if (acao != null) ...[const SizedBox(height: AppSpacing.md), acao],
        ],
      ),
    );
  }
}

/// Situação de uma quadra ou reserva ("Publicada", "Desativada",
/// "Confirmada").
class EtiquetaSituacao extends StatelessWidget {
  const EtiquetaSituacao({super.key, required this.texto, this.ativa = true});

  final String texto;

  /// Desligada, a etiqueta fica cinza.
  final bool ativa;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.smd,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: ativa ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: ativa ? AppColors.onPrimaryLight : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Cartão branco com borda fina e cantos de 16 (Figma: cartões do painel).
class CartaoContorno extends StatelessWidget {
  const CartaoContorno({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.divider),
      ),
      child: child,
    );
  }
}

/// Rótulo pequeno e valor em negrito embaixo (Figma: "Quadra / Real Clube").
class RotuloValor extends StatelessWidget {
  const RotuloValor({super.key, required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(valor, style: text.titleLarge),
        ],
      ),
    );
  }
}

/// Duas colunas lado a lado em telas largas e uma embaixo da outra no
/// celular.
class DuasColunas extends StatelessWidget {
  const DuasColunas({
    super.key,
    required this.esquerda,
    required this.direita,
    this.flexEsquerda = 1,
    this.flexDireita = 1,
    this.espaco = AppSpacing.xl,
    this.larguraMinima = 840,
  });

  final Widget esquerda;
  final Widget direita;
  final int flexEsquerda;
  final int flexDireita;
  final double espaco;

  /// Abaixo desta largura, as colunas ficam empilhadas.
  final double larguraMinima;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < larguraMinima) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              esquerda,
              SizedBox(height: espaco),
              direita,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: flexEsquerda, child: esquerda),
            SizedBox(width: espaco),
            Expanded(flex: flexDireita, child: direita),
          ],
        );
      },
    );
  }
}

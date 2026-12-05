import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/not_found_page.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../domain/quadra.dart';
import '../widgets/editor_janelas.dart';
import '../widgets/quadra_carregada.dart';

/// Resultado de uma ação na quadra, que dá nome ao fim do endereço
/// (`/proprietario/quadras/:id/publicada`).
enum ResultadoQuadra {
  /// Figma P08 "Quadra publicada".
  publicada,

  /// Figma P20 "Alterações salvas".
  salva,

  /// Figma P19 "Quadra desativada".
  desativada;

  static ResultadoQuadra? pelo(String nome) {
    for (final resultado in values) {
      if (resultado.name == nome) return resultado;
    }
    return null;
  }
}

/// Tela de confirmação depois de publicar, salvar ou desativar uma quadra.
class ResultadoQuadraPage extends StatelessWidget {
  const ResultadoQuadraPage({
    super.key,
    required this.quadraId,
    required this.resultado,
  });

  final String quadraId;

  /// Fim do endereço; um valor desconhecido mostra "página não encontrada".
  final String resultado;

  @override
  Widget build(BuildContext context) {
    final tipo = ResultadoQuadra.pelo(resultado);
    if (tipo == null) {
      return const NotFoundPage(homePath: AppRoutes.proprietarioQuadras);
    }
    return QuadraCarregada(
      quadraId: quadraId,
      builder: (context, quadra) => switch (tipo) {
        ResultadoQuadra.publicada => _Publicada(quadra: quadra),
        ResultadoQuadra.salva => _Simples(
          titulo: 'Alterações salvas',
          subtitulo: 'As informações da sua quadra foram atualizadas.',
          quadra: quadra,
          texto: 'Confira o anúncio ou continue gerenciando suas quadras.',
          verAnuncio: quadra.ativa,
        ),
        ResultadoQuadra.desativada => _Simples(
          titulo: 'Quadra desativada',
          subtitulo: 'O anúncio não está disponível para novas reservas.',
          quadra: quadra,
          etiqueta: 'Desativada',
          texto:
              'As locações anteriores continuam disponíveis nos relatórios '
              'do espaço.',
          rotuloVoltar: 'Voltar às minhas quadras',
        ),
      },
    );
  }
}

Widget _botaoMinhasQuadras(BuildContext context, String rotulo) => FilledButton(
  key: const Key('ver-minhas-quadras'),
  style: estiloPrincipalCompacto,
  onPressed: () => context.go(AppRoutes.proprietarioQuadras),
  child: Text(rotulo),
);

Widget _botaoVerAnuncio(BuildContext context, Quadra quadra) => OutlinedButton(
  key: const Key('ver-anuncio'),
  style: estiloContornoMedio,
  onPressed: () => context.go(AppRoutes.horariosDaQuadra(quadra.id)),
  child: const Text('Ver anúncio'),
);

class _Publicada extends StatelessWidget {
  const _Publicada({required this.quadra});

  final Quadra quadra;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final apoio = text.bodyLarge?.copyWith(color: AppColors.textSecondary);

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Sua quadra já está no BateBola!',
            subtitulo:
                'Os jogadores já podem consultar a disponibilidade e reservar '
                'seus horários.',
          ),
          const SizedBox(height: AppSpacing.lg),
          DuasColunas(
            esquerda: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              child: AspectRatio(
                aspectRatio: 500 / 324,
                child: FotoDaQuadra(url: quadra.fotoUrl),
              ),
            ),
            direita: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 32,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                const EtiquetaSituacao(texto: 'Publicada'),
                const SizedBox(height: AppSpacing.md),
                Text(
                  quadra.nome,
                  style: text.headlineMedium?.copyWith(fontSize: 28),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  resumoFuncionamento(janelasDaQuadra(quadra)),
                  style: apoio,
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _botaoMinhasQuadras(context, 'Ver minhas quadras'),
                    _botaoVerAnuncio(context, quadra),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Simples extends StatelessWidget {
  const _Simples({
    required this.titulo,
    required this.subtitulo,
    required this.quadra,
    required this.texto,
    this.etiqueta,
    this.verAnuncio = false,
    this.rotuloVoltar = 'Ver minhas quadras',
  });

  final String titulo;
  final String subtitulo;
  final Quadra quadra;
  final String texto;
  final String? etiqueta;
  final bool verAnuncio;
  final String rotuloVoltar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final etiqueta = this.etiqueta;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloPagina(titulo: titulo, subtitulo: subtitulo),
          const SizedBox(height: AppSpacing.lg),
          CartaoContorno(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (etiqueta != null) ...[
                  EtiquetaSituacao(texto: etiqueta, ativa: false),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  quadra.nome,
                  style: text.headlineMedium?.copyWith(fontSize: 28),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  texto,
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _botaoMinhasQuadras(context, rotuloVoltar),
                    if (verAnuncio) _botaoVerAnuncio(context, quadra),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

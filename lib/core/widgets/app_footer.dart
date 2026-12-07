import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../versao.dart';
import 'app_logo.dart';

/// O que os links do rodapé fazem. Quem monta a estrutura do app (que conhece
/// o login e as rotas) informa; sem ele, os links ficam sem ação.
class AcoesRodape extends InheritedWidget {
  const AcoesRodape({
    super.key,
    required this.onVerQuadras,
    required this.onAnunciar,
    this.naListaDeQuadras = false,
    required super.child,
  });

  final VoidCallback onVerQuadras;
  final VoidCallback onAnunciar;

  /// A página atual já é a lista de quadras: "Ver quadras" só rola até o
  /// topo, onde ficam os filtros e a quadra azul.
  final bool naListaDeQuadras;

  static AcoesRodape? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AcoesRodape>();

  @override
  bool updateShouldNotify(AcoesRodape old) =>
      old.naListaDeQuadras != naListaDeQuadras;
}

/// Rodapé de todo o site (Figma "Rodapé · continuidade em azul-escuro"):
/// logo e links no azul-escuro e, embaixo, uma quadra de saibro em perspectiva
/// com uma bola quicando.
///
/// A quadra vai de uma ponta à outra da tela e encosta no fim da página: se a
/// janela estica, a quadra estica junto e o rodapé cresce para cima.
class AppFooter extends StatefulWidget {
  const AppFooter({super.key});

  /// Liga o quique da bola. Os testes desligam, porque uma animação sem fim
  /// impede o `pumpAndSettle` de terminar.
  static bool animar = true;

  @override
  State<AppFooter> createState() => _AppFooterState();
}

// Medidas do Figma (frame de 1440 px).
const _larguraFigma = 1440.0;
const _larguraGrupo = 1997.0;
const _larguraQuadra = 1489.429;
const _alturaQuadra = 309.258;
const _topoQuadra = 41.6;
const _alturaMetade = 189.992;
const _larguraMetade = 743.328;
const _topoMetade = 119.27;
const _alturaVisivel = _topoQuadra + _alturaQuadra; // 350,86
const _diametroBola = 37.3424;
const _sombraBola = 34.142;
const _chao = 133.3; // centro da bola ao tocar a quadra
const _topoQuique = 25.0; // centro da bola no ponto mais alto
const _quiquesPorTrecho = 5;
const _bolaInicio = 381.6; // x do centro, no grupo de 1997 px
const _caminho = 'assets/images/rodape';

class _AppFooterState extends State<AppFooter>
    with SingleTickerProviderStateMixin {
  late final _movimento = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool _animar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animar =
        AppFooter.animar &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (_animar == animar) return;
    _animar = animar;
    if (animar) {
      _movimento.repeat(reverse: true);
    } else {
      _movimento.value = 0.3;
    }
  }

  @override
  void dispose() {
    _movimento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final acoes = AcoesRodape.maybeOf(context);
    void verQuadras() {
      if (acoes == null) return;
      if (!acoes.naListaDeQuadras) return acoes.onVerQuadras();
      Scrollable.maybeOf(context)?.position.animateTo(
        0,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final largura = constraints.maxWidth;
        final larga = largura >= 720;
        // A quadra acompanha a largura; em telas estreitas não encolhe
        // abaixo de metade, e as pontas saem da tela.
        final escala = (largura / _larguraFigma).clamp(0.5, double.infinity);

        // A faixa azul sobe 2 px por cima da seção anterior: quando a emenda
        // cai no meio de um pixel da tela, o fundo branco aparecia como uma
        // linha clara entre a chuva de bolinhas e o rodapé.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: -2,
              height: 4,
              child: ColoredBox(color: AppColors.navy),
            ),
            ColoredBox(
              color: AppColors.navy,
              child: Column(
                children: [
                  _Topo(
                    larga: larga,
                    // 34 px é o do Figma; em janelas médias os links encolhem
                    // para caber ao lado do logo.
                    fonte: largura >= 1000 ? 34 : (larga ? 24 : 22),
                    onVerQuadras: acoes == null ? null : verQuadras,
                    onAnunciar: acoes?.onAnunciar,
                  ),
                  ExcludeSemantics(
                    child: SizedBox(
                      width: largura,
                      height: _alturaVisivel * escala,
                      child: ClipRect(
                        child: _Quadra(
                          largura: largura,
                          escala: escala,
                          movimento: _movimento,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Topo extends StatelessWidget {
  const _Topo({
    required this.larga,
    required this.fonte,
    required this.onVerQuadras,
    required this.onAnunciar,
  });

  final bool larga;
  final double fonte;
  final VoidCallback? onVerQuadras;
  final VoidCallback? onAnunciar;

  @override
  Widget build(BuildContext context) {
    final links = Column(
      crossAxisAlignment: larga
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _LinkRodape(
          chave: const Key('rodape-ver-quadras'),
          texto: 'Ver quadras',
          fonte: fonte,
          onTap: onVerQuadras,
        ),
        SizedBox(height: larga ? 26 : 12),
        _LinkRodape(
          chave: const Key('rodape-anunciar'),
          texto: 'Anunciar minha quadra',
          fonte: fonte,
          onTap: onAnunciar,
        ),
      ],
    );
    final versao = Text(
      rotuloVersao(),
      key: const Key('rodape-versao'),
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 11,
        color: Colors.white54,
      ),
    );
    final logo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: AppLogo(size: larga ? 69.8 : 56, bolaInclinada: true),
        ),
        const SizedBox(height: 8),
        versao,
      ],
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1067 + 48),
        child: larga
            ? SizedBox(
                height: 157,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 33, 24, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      logo,
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: links,
                      ),
                    ],
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [logo, const SizedBox(height: 28), links],
                ),
              ),
      ),
    );
  }
}

class _LinkRodape extends StatelessWidget {
  const _LinkRodape({
    required this.chave,
    required this.texto,
    required this.fonte,
    required this.onTap,
  });

  final Key chave;
  final String texto;
  final double fonte;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: texto,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: chave,
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Text(
          texto,
          style: TextStyle(
            fontFamily: AppTypography.fontFamilyAlternates,
            fontWeight: FontWeight.w700,
            fontSize: fonte,
            height: 1,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Quadra (duas metades espelhadas + rede) e bola, nas medidas do Figma
/// multiplicadas por [escala], centradas na largura disponível.
class _Quadra extends StatelessWidget {
  const _Quadra({
    required this.largura,
    required this.escala,
    required this.movimento,
  });

  final double largura;
  final double escala;
  final Animation<double> movimento;

  @override
  Widget build(BuildContext context) {
    final s = escala;
    final centro = largura / 2;
    final grupoEsquerda = centro + 0.5 * s - _larguraGrupo * s / 2;
    final quadraEsquerda = centro - _larguraQuadra * s / 2;
    final metadeTopo = (_topoQuadra + _topoMetade) * s;

    Widget metade({required bool espelhada}) {
      final svg = SvgPicture.asset(
        '$_caminho/quadra-esquerda.svg',
        width: _larguraMetade * s,
        height: _alturaMetade * s,
        fit: BoxFit.fill,
      );
      return espelhada ? Transform.flip(flipX: true, child: svg) : svg;
    }

    Widget barra(double x, double larg, Color cor) => Positioned(
      left: quadraEsquerda + x * s,
      top: _topoQuadra * s,
      width: larg * s,
      height: _alturaQuadra * s,
      child: ColoredBox(color: cor),
    );

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: quadraEsquerda,
          top: metadeTopo,
          child: metade(espelhada: false),
        ),
        Positioned(
          left: quadraEsquerda + 746.1 * s,
          top: metadeTopo,
          child: metade(espelhada: true),
        ),
        barra(737.78, 5.547, AppColors.navy),
        barra(746.1, 5.547, AppColors.navy),
        barra(743.33, 2.774, Colors.white),
        AnimatedBuilder(
          animation: movimento,
          builder: (context, _) {
            final p = _posicaoBola(movimento.value);
            return Positioned(
              left: grupoEsquerda + (p.dx - _diametroBola / 2) * s,
              top: (p.dy - _diametroBola / 2) * s,
              child: _Bola(diametro: _diametroBola * s),
            );
          },
        ),
      ],
    );
  }

  /// Centro da bola no grupo do Figma, em [t] de 0 a 1 (vai e volta): cruza a
  /// quadra por cima da rede, quicando [_quiquesPorTrecho] vezes.
  static Offset _posicaoBola(double t) {
    final x = _bolaInicio + (_larguraGrupo - 2 * _bolaInicio) * t;
    final f = (t * _quiquesPorTrecho) % 1;
    final y = _chao - (_chao - _topoQuique) * 4 * f * (1 - f);
    return Offset(x, y);
  }
}

class _Bola extends StatelessWidget {
  const _Bola({required this.diametro});

  final double diametro;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: diametro,
        height: diametro,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Sombra: a bola projetada 34 px abaixo, bem escura e fina.
            Positioned(
              left: 0,
              top: _sombraBola * diametro / _diametroBola,
              width: diametro,
              height: diametro,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.25),
                ),
              ),
            ),
            SvgPicture.asset(
              '$_caminho/bola.svg',
              width: diametro,
              height: diametro,
              fit: BoxFit.fill,
            ),
            Positioned(
              left: diametro * 0.1544,
              top: diametro * 0.0038,
              right: diametro * 0.006,
              bottom: diametro * 0.1649,
              child: SvgPicture.asset(
                '$_caminho/bola-detalhe.svg',
                fit: BoxFit.fill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

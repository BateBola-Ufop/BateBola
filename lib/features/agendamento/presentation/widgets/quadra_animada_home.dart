import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Ilustração da home com o ciclo de Smart Animate da bola.
class QuadraAnimadaHome extends StatefulWidget {
  const QuadraAnimadaHome({super.key, this.cabecalho});

  /// Texto da abertura, pintado atrás da bola.
  final Widget? cabecalho;

  @override
  State<QuadraAnimadaHome> createState() => _QuadraAnimadaHomeState();
}

class _QuadraAnimadaHomeState extends State<QuadraAnimadaHome>
    with SingleTickerProviderStateMixin {
  static const _largura = 1440.0;
  static const _altura = 283.0;
  static const _sobreposicaoCabecalho = 28.0;
  static const _duracao = Duration(milliseconds: 2400);
  static const _inicio = Offset(261.60, 83.32);
  static const _segundo = Offset(484.35, 37.07);
  static const _ultimo = Offset(509.74, 112.78);

  // Os pontos do Figma fecham um ciclo. As alças mantêm a direção da bola
  // ao passar pelo início do trajeto.
  static final _trajeto = CatmullRomSpline.precompute(
    const [
      _inicio,
      _segundo,
      Offset(702.85, 0.02),
      Offset(962.11, 150.70),
      Offset(1205.22, 97.50),
      Offset(939.03, 29.15),
      Offset(700.54, -10.97),
      _ultimo,
      _inicio,
    ],
    startHandle: _ultimo,
    endHandle: _segundo,
  );

  late final _movimento = AnimationController(vsync: this, duration: _duracao)
    ..addStatusListener(_aoMudarEstado);
  Timer? _reinicio;
  bool _animar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animar =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (_animar == animar) return;

    _animar = animar;
    _reinicio?.cancel();
    if (animar) {
      _movimento.forward(from: 0);
    } else {
      _movimento.reset();
    }
  }

  void _aoMudarEstado(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _reinicio = Timer(Duration.zero, () => _movimento.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _reinicio?.cancel();
    _movimento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final escala = constraints.maxWidth / _largura;
        final cabecalho = widget.cabecalho;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (cabecalho == null)
              SizedBox(width: constraints.maxWidth, height: _altura * escala)
            else
              Padding(
                padding: EdgeInsets.only(
                  bottom: (_altura - _sobreposicaoCabecalho) * escala,
                ),
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: RepaintBoundary(child: cabecalho),
                ),
              ),
            Positioned(
              left: 182 * escala,
              bottom: (_altura - 29 - 223) * escala,
              width: 1074 * escala,
              height: 223 * escala,
              child: RepaintBoundary(
                child: Image.asset(
                  'assets/images/quadra-abertura.png',
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Positioned(
              left: 0,
              bottom: (_altura - 55) * escala,
              width: 34 * escala,
              height: 55 * escala,
              child: AnimatedBuilder(
                animation: _movimento,
                child: RepaintBoundary(
                  child: Image.asset(
                    'assets/images/bola-abertura.png',
                    key: const Key('bola-home'),
                    excludeFromSemantics: true,
                  ),
                ),
                builder: (context, bola) {
                  final posicao = _trajeto.transform(_movimento.value);
                  // A imagem inclui a margem lateral da sombra da bola.
                  return Transform.translate(
                    offset: posicao.translate(-3.5, 0) * escala,
                    child: bola,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Costura clara da bola (Figma).
const _costura = Color(0xFFEFEAD2);

/// Desenha uma bola de tênis (corpo amarelo + costura clara) centrada em
/// [centro]. Usada pela bola gigante e pelas 72 bolinhas da chuva da home.
void pintarBolaTenis(
  Canvas canvas,
  Offset centro,
  double raio, {
  double rotacao = 0,
}) {
  canvas.save();
  canvas.translate(centro.dx, centro.dy);
  canvas.rotate(rotacao);

  final circulo = Rect.fromCircle(center: Offset.zero, radius: raio);
  canvas.drawCircle(Offset.zero, raio, Paint()..color = AppColors.ball);

  canvas.clipPath(Path()..addOval(circulo));
  final d = raio * 2;
  final costura = Path()
    ..moveTo(-raio + d * 0.22, -raio - d * 0.02)
    ..cubicTo(
      -raio + d * 0.30,
      -raio + d * 0.45,
      -raio + d * 0.62,
      -raio + d * 0.74,
      raio + d * 0.03,
      -raio + d * 0.80,
    );
  canvas.drawPath(
    costura,
    Paint()
      ..color = _costura
      ..style = PaintingStyle.stroke
      ..strokeWidth = d * 0.065
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}

/// Bola de tênis como widget.
class BolaTenis extends StatelessWidget {
  const BolaTenis({super.key, required this.tamanho, this.rotacao = 0});

  final double tamanho;
  final double rotacao;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(tamanho), painter: _PintorBola(rotacao));
}

class _PintorBola extends CustomPainter {
  _PintorBola(this.rotacao);

  final double rotacao;

  @override
  void paint(Canvas canvas, Size size) => pintarBolaTenis(
    canvas,
    size.center(Offset.zero),
    math.min(size.width, size.height) / 2,
    rotacao: rotacao,
  );

  @override
  bool shouldRepaint(_PintorBola old) => old.rotacao != rotacao;
}

/// Bola gigante da home: o SVG exato do Figma ("Bola gigante · identidade
/// BateBola"), que gira em [rotacao] radianos.
class BolaGigante extends StatelessWidget {
  const BolaGigante({super.key, required this.tamanho, this.rotacao = 0});

  final double tamanho;
  final double rotacao;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: rotacao,
    child: SvgPicture.asset(
      'assets/images/bola-gigante.svg',
      width: tamanho,
      height: tamanho,
    ),
  );
}

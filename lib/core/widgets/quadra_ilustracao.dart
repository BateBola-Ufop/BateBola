import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Quadra de tênis em perspectiva, desenhada (sem imagem), como no Figma:
/// azul na capa dos cartões e saibro no rodapé.
class QuadraIlustracao extends StatelessWidget {
  const QuadraIlustracao({
    super.key,
    this.piso = const Color(0xFF2F6FE0),
    this.borda = AppColors.navy,
    this.fundo,
    this.mostrarBola = true,
  });

  /// Cor do piso.
  final Color piso;

  /// Cor da faixa em volta do piso.
  final Color borda;

  /// Cor de fundo atrás da quadra; transparente quando `null`.
  final Color? fundo;

  final bool mostrarBola;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _QuadraPainter(
        piso: piso,
        borda: borda,
        fundo: fundo,
        mostrarBola: mostrarBola,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _QuadraPainter extends CustomPainter {
  _QuadraPainter({
    required this.piso,
    required this.borda,
    required this.fundo,
    required this.mostrarBola,
  });

  final Color piso;
  final Color borda;
  final Color? fundo;
  final bool mostrarBola;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (fundo != null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = fundo!);
    }

    // Trapézio da quadra na metade de baixo.
    final topo = h * 0.48;
    final base = h * 0.94;
    Offset p(double fx, double fy) {
      // fx de 0 a 1 ao longo da largura, fy de 0 (fundo) a 1 (frente).
      final y = topo + (base - topo) * fy;
      final recuo = w * 0.14 * (1 - fy);
      return Offset(recuo + (w - 2 * recuo) * fx, y);
    }

    Path quad(double x0, double y0, double x1, double y1) => Path()
      ..moveTo(p(x0, y0).dx, p(x0, y0).dy)
      ..lineTo(p(x1, y0).dx, p(x1, y0).dy)
      ..lineTo(p(x1, y1).dx, p(x1, y1).dy)
      ..lineTo(p(x0, y1).dx, p(x0, y1).dy)
      ..close();

    canvas.drawPath(quad(0, 0, 1, 1), Paint()..color = borda);
    canvas.drawPath(quad(0.03, 0.08, 0.97, 0.92), Paint()..color = piso);

    final linha = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.006).clamp(1.0, 3.0);
    // Linhas laterais e de fundo.
    canvas.drawPath(quad(0.05, 0.12, 0.95, 0.88), linha);
    canvas.drawLine(p(0.05, 0.22), p(0.95, 0.22), linha);
    canvas.drawLine(p(0.05, 0.78), p(0.95, 0.78), linha);
    // Linhas de saque e linha central.
    canvas.drawLine(p(0.25, 0.22), p(0.2, 0.78), linha);
    canvas.drawLine(p(0.75, 0.22), p(0.8, 0.78), linha);
    canvas.drawLine(p(0.225, 0.5), p(0.775, 0.5), linha);

    // Rede: poste vertical no meio.
    final rede = Paint()
      ..color = Colors.white
      ..strokeWidth = (w * 0.005).clamp(1.0, 3.0);
    canvas.drawLine(Offset(w / 2, h * 0.2), Offset(w / 2, base), rede);
    canvas.drawLine(
      Offset(w / 2 + rede.strokeWidth, h * 0.2),
      Offset(w / 2 + rede.strokeWidth, base),
      Paint()
        ..color = AppColors.navy
        ..strokeWidth = rede.strokeWidth,
    );

    if (mostrarBola) {
      final raio = (h * 0.035).clamp(4.0, 18.0);
      final centro = Offset(w * 0.12, h * 0.36);
      canvas.drawCircle(
        centro.translate(0, raio * 1.6),
        raio * 0.9,
        Paint()..color = Colors.black.withValues(alpha: 0.25),
      );
      canvas.drawCircle(centro, raio, Paint()..color = AppColors.ball);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadraPainter old) =>
      old.piso != piso ||
      old.borda != borda ||
      old.fundo != fundo ||
      old.mostrarBola != mostrarBola;
}

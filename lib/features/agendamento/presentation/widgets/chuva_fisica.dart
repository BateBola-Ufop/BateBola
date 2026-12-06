import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bola_tenis.dart';

/// Chuva de bolinhas com física: cada bolinha cai com gravidade, colide com
/// as outras, com o chão e com as laterais, rola e se acomoda num monte
/// (efeito de "pilha" de objetos caindo).
///
/// Integração de Verlet com correção de posição: simples, estável e barata
/// para algumas dezenas de corpos.
///
/// As medidas vêm da área da seção ([ajustarArea]); o tamanho das bolinhas
/// acompanha a largura, para o monte sempre caber na faixa de baixo.
class SimulacaoChuva extends ChangeNotifier {
  SimulacaoChuva({
    this.quantidade = 72,
    this.explosao = 6,
    this.alturaPilha = 230,
    this.margemChao = 12,
  });

  /// Total de bolinhas (Figma: 72).
  final int quantidade;

  /// Quantas saem do ponto onde a bola gigante some (Figma: 6).
  final int explosao;

  /// Altura da faixa que o monte deve ocupar, a partir do chão.
  final double alturaPilha;

  /// Espaço entre o chão da simulação e o fim da seção.
  final double margemChao;

  static const _gravidade = 2600.0; // px/s²
  static const _passo = 1 / 120; // s
  static const _iteracoes = 4;
  static const _amortecimento = 0.996;
  static const _atritoChao = 0.86;

  /// Abaixo deste deslocamento por passo (px), a bolinha é dada como parada.
  static const _repouso = 0.12;

  /// Intervalo entre as 6 da explosão (Figma: 55 ms).
  static const _intervaloExplosaoMs = 55.0;

  /// Janela em que as outras bolinhas começam a cair.
  static const _janelaQuedaMs = 2900.0;

  /// Tempo máximo até considerar o monte assentado.
  static const _limiteMs = 7000.0;

  final List<_Corpo> _corpos = [];
  Size _area = Size.zero;
  Offset _origem = Offset.zero;

  double _tempoMs = 0;
  double _acumulado = 0;
  int _quadrosParados = 0;

  bool _comecou = false;
  bool _assentou = false;

  bool get comecou => _comecou;

  /// Todas caíram e pararam.
  bool get assentou => _assentou;

  /// Informa o tamanho da seção e o ponto de onde sai a explosão. Se a
  /// largura mudar com o monte já pronto, recalcula o monte na hora.
  void ajustarArea(Size area, Offset origem) {
    if (area == _area) return;
    final mudouLargura = area.width != _area.width;
    _area = area;
    _origem = origem;
    if (_corpos.isEmpty || mudouLargura) {
      _criarCorpos();
      if (_assentou) _assentarAgora();
    }
  }

  /// Começa a chuva (a partir de agora, [avancar] move as bolinhas).
  void comecar() {
    if (_comecou) return;
    _comecou = true;
    _tempoMs = 0;
    notifyListeners();
  }

  /// Pula a animação e mostra o monte final ("reduzir movimento").
  void assentarDireto() {
    _comecou = true;
    _assentou = true;
    if (_area != Size.zero) _assentarAgora();
    notifyListeners();
  }

  /// Avança [dtMs] milissegundos de simulação.
  void avancar(double dtMs) {
    if (!_comecou || _assentou || _area == Size.zero) return;
    _acumulado += math.min(dtMs, 50) / 1000; // evita saltos após pausa
    while (_acumulado >= _passo) {
      _passoFisico();
      _acumulado -= _passo;
    }
    _conferirRepouso();
    notifyListeners();
  }

  /// Centro e raio de cada bolinha já solta (para os testes).
  @visibleForTesting
  List<(Offset, double)> get bolinhas => [
    for (final c in _corpos)
      if (c.ativo) (Offset(c.x, c.y), c.r),
  ];

  void pintar(Canvas canvas) {
    if (!_comecou) return;
    for (final c in _corpos) {
      if (!c.ativo) continue;
      pintarBolaTenis(canvas, Offset(c.x, c.y), c.r, rotacao: c.angulo);
    }
  }

  // ---- montagem -------------------------------------------------------------

  /// Raio médio para que [quantidade] bolinhas ocupem ~[alturaPilha].
  double get _raioMedio {
    // Fração da faixa coberta pelas bolinhas, se fossem achatadas. Com
    // folgas entre os círculos, 0,55 deixa o topo do monte perto de
    // [alturaPilha] (maior = bolinhas maiores e monte mais alto).
    const ocupacao = 0.55;
    final porBola = _area.width * alturaPilha * ocupacao / quantidade;
    return math.sqrt(porBola / math.pi);
  }

  void _criarCorpos() {
    final r = math.Random(24263);
    final medio = _raioMedio;
    _corpos
      ..clear()
      ..addAll(
        List.generate(quantidade, (i) {
          final raio = medio * (0.8 + r.nextDouble() * 0.4);
          final eExplosao = i < explosao;
          final inicio = eExplosao
              ? i * _intervaloExplosaoMs
              : 180 + r.nextDouble() * _janelaQuedaMs;
          final c = _Corpo(
            r: raio,
            inicioMs: inicio,
            angulo: r.nextDouble() * math.pi * 2,
            sorteioX: r.nextDouble(),
            sorteioY: r.nextDouble(),
            sorteioV: r.nextDouble() * 2 - 1,
            explosao: eExplosao,
          );
          return c;
        }),
      );
  }

  void _soltar(_Corpo c) {
    c.ativo = true;
    if (c.explosao) {
      // Abre em leque a partir da bola gigante.
      c.x = _origem.dx;
      c.y = _origem.dy;
      final vx = c.sorteioV * 520;
      const vy = -380.0;
      c.px = c.x - vx * _passo;
      c.py = c.y - vy * _passo;
    } else {
      c.x = c.r + c.sorteioX * (_area.width - c.r * 2);
      c.y = -c.r - c.sorteioY * 80;
      final vx = c.sorteioV * 60;
      const vy = 200.0;
      c.px = c.x - vx * _passo;
      c.py = c.y - vy * _passo;
    }
  }

  /// Roda a simulação inteira de uma vez, até o monte parar.
  void _assentarAgora() {
    _tempoMs = 0;
    _acumulado = 0;
    _quadrosParados = 0;
    for (final c in _corpos) {
      c.ativo = false;
    }
    final salvo = _assentou;
    _assentou = false;
    var passos = 0;
    while (!_assentou && passos < 2400) {
      _passoFisico();
      if (passos % 2 == 0) _conferirRepouso();
      passos++;
    }
    _assentou = salvo || _assentou;
  }

  // ---- física ---------------------------------------------------------------

  void _passoFisico() {
    _tempoMs += _passo * 1000;
    for (final c in _corpos) {
      if (!c.ativo && _tempoMs >= c.inicioMs) _soltar(c);
    }

    const g = _gravidade * _passo * _passo;
    for (final c in _corpos) {
      if (!c.ativo) continue;
      final vx = (c.x - c.px) * _amortecimento;
      final vy = (c.y - c.py) * _amortecimento;
      c.px = c.x;
      c.py = c.y;
      c.x += vx;
      c.y += vy + g;
    }

    final chao = _area.height - margemChao;
    for (var it = 0; it < _iteracoes; it++) {
      for (var i = 0; i < _corpos.length; i++) {
        final a = _corpos[i];
        if (!a.ativo) continue;
        for (var j = i + 1; j < _corpos.length; j++) {
          final b = _corpos[j];
          if (!b.ativo) continue;
          final dx = b.x - a.x;
          final dy = b.y - a.y;
          final soma = a.r + b.r;
          final d2 = dx * dx + dy * dy;
          if (d2 >= soma * soma || d2 == 0) continue;
          final d = math.sqrt(d2);
          final sobra = (soma - d) / d * 0.5;
          // Massa proporcional à área: a bolinha menor cede mais.
          final ma = a.r * a.r, mb = b.r * b.r;
          final fa = mb / (ma + mb) * 2, fb = ma / (ma + mb) * 2;
          a.x -= dx * sobra * fa;
          a.y -= dy * sobra * fa;
          b.x += dx * sobra * fb;
          b.y += dy * sobra * fb;
        }
      }
      for (final c in _corpos) {
        if (!c.ativo) continue;
        if (c.y + c.r > chao) {
          c.y = chao - c.r;
          // Atrito com o chão: freia o deslizamento.
          c.px = c.x - (c.x - c.px) * _atritoChao;
        }
        if (c.x - c.r < 0) {
          c.x = c.r;
        } else if (c.x + c.r > _area.width) {
          c.x = _area.width - c.r;
        }
      }
    }

    for (final c in _corpos) {
      if (!c.ativo) continue;
      // Quase parada: "dorme", para o monte não ficar tremendo.
      final vx = c.x - c.px, vy = c.y - c.py;
      if (vx * vx + vy * vy < _repouso * _repouso) {
        c.px = c.x;
        c.py = c.y;
      }
      // Gira conforme rola.
      c.angulo += (c.x - c.px) / c.r;
    }
  }

  void _conferirRepouso() {
    if (_tempoMs >= _limiteMs) {
      _assentou = true;
      return;
    }
    final todasSoltas = _corpos.every((c) => c.ativo);
    if (!todasSoltas) return;
    // Com as bolinhas paradas "dormindo", basta olhar a mais rápida.
    var maior = 0.0;
    for (final c in _corpos) {
      final v = (c.x - c.px).abs() + (c.y - c.py).abs();
      if (v > maior) maior = v;
    }
    _quadrosParados = maior < _repouso * 2 ? _quadrosParados + 1 : 0;
    if (_quadrosParados > 20) _assentou = true;
  }
}

class _Corpo {
  _Corpo({
    required this.r,
    required this.inicioMs,
    required this.angulo,
    required this.sorteioX,
    required this.sorteioY,
    required this.sorteioV,
    required this.explosao,
  });

  final double r;
  final double inicioMs;
  final double sorteioX;
  final double sorteioY;
  final double sorteioV;
  final bool explosao;

  double angulo;
  bool ativo = false;
  double x = 0, y = 0, px = 0, py = 0;
}

/// Desenha a [simulacao] na seção e informa a ela o tamanho da área.
class PintorChuva extends CustomPainter {
  PintorChuva(this.simulacao, this.origem) : super(repaint: simulacao);

  final SimulacaoChuva simulacao;

  /// Ponto de onde sai a explosão, a partir do tamanho da seção.
  final Offset Function(Size) origem;

  @override
  void paint(Canvas canvas, Size size) {
    simulacao.ajustarArea(size, origem(size));
    simulacao.pintar(canvas);
  }

  @override
  bool shouldRepaint(PintorChuva old) => old.simulacao != simulacao;
}

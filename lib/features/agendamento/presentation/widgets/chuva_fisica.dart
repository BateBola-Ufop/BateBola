import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bola_tenis.dart';

/// Chuva de bolinhas com física: uma enxurrada de bolinhas cai rápido, quica
/// no chão, colide com as outras e com as laterais, rola e se acomoda num
/// monte. O cursor do mouse empurra as bolinhas ([empurrar]): elas abrem um
/// vazio ao redor dele, se afastam, quicam e voltam a se empilhar.
///
/// Integração de Verlet com correção de posição: simples, estável e barata
/// para algumas dezenas de corpos.
///
/// As medidas vêm da área da seção ([ajustarArea]); o tamanho das bolinhas
/// acompanha a largura, para o monte sempre caber na faixa de baixo.
class SimulacaoChuva extends ChangeNotifier {
  SimulacaoChuva({
    this.quantidade = 150,
    this.explosao = 6,
    this.alturaPilha = 230,
    this.margemChao = 12,
  });

  /// Total de bolinhas (o Figma tem 72; aqui são mais, para dar o efeito de
  /// "enxurrada" e deixar o monte cheio para o mouse revirar).
  final int quantidade;

  /// Quantas saem do ponto onde a bola gigante some (Figma: 6).
  final int explosao;

  /// Altura da faixa que o monte deve ocupar, a partir do chão.
  final double alturaPilha;

  /// Espaço entre o chão da simulação e o fim da seção.
  final double margemChao;

  static const _gravidade = 4200.0; // px/s²
  static const _passo = 1 / 120; // s
  static const _iteracoes = 4;
  static const _amortecimento = 0.996;
  static const _atritoChao = 0.86;

  /// Abaixo deste deslocamento por passo (px), a bolinha é dada como parada.
  static const _repouso = 0.12;

  /// Intervalo entre as 6 da explosão (Figma: 55 ms).
  static const _intervaloExplosaoMs = 55.0;

  /// Janela em que as outras bolinhas começam a cair.
  static const _janelaQuedaMs = 1300.0;

  /// Quique no chão: fração da velocidade vertical devolvida.
  static const _quique = 0.42;

  /// Só quica se bater com pelo menos isto (px por passo); abaixo, absorve.
  static const _quiqueMinimo = 1.6;

  /// Raio de ação do cursor (px) e força da repulsão por passo.
  static const _raioCursor = 96.0;
  static const _forcaCursor = 0.3;
  static const _empurraoMaximo = 9.0;

  /// Tempo máximo até considerar o monte assentado.
  static const _limiteMs = 5500.0;

  final List<_Corpo> _corpos = [];
  Size _area = Size.zero;
  Offset _origem = Offset.zero;

  double _tempoMs = 0;
  double _acumulado = 0;
  int _quadrosParados = 0;

  bool _comecou = false;
  bool _assentou = false;

  /// Tudo parado agora (diferente de [assentou], que fica ligado depois da
  /// primeira vez): o mouse "acorda" o monte e ele volta a ficar quieto.
  bool _quieta = false;

  /// Posição do cursor na área, ou nulo quando está fora dela.
  Offset? _cursor;

  bool get comecou => _comecou;

  /// Todas caíram e pararam.
  bool get assentou => _assentou;

  /// Nada se mexendo no momento (o relógio pode parar até o próximo toque).
  bool get quieta => _quieta;

  /// Posição do cursor (para os testes).
  @visibleForTesting
  Offset? get cursor => _cursor;

  /// Informa onde está o cursor (nulo = saiu da área). Depois do monte
  /// pronto, mexer o mouse sobre ele acorda a simulação.
  void empurrar(Offset? posicao) {
    _cursor = posicao;
    if (posicao != null && _comecou && _quieta) {
      _quieta = false;
      _quadrosParados = 0;
    }
  }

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
    _quieta = true;
    if (_area != Size.zero) _assentarAgora();
    notifyListeners();
  }

  /// Avança [dtMs] milissegundos de simulação.
  void avancar(double dtMs) {
    if (!_comecou || _quieta || _area == Size.zero) return;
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

  /// Em telas estreitas há menos bolinhas, para o monte não ficar apertado.
  int get _total =>
      _area.width < 700 ? (quantidade * 0.55).round() : quantidade;

  /// Raio médio para que [quantidade] bolinhas ocupem ~[alturaPilha].
  double get _raioMedio {
    // Fração da faixa coberta pelas bolinhas, se fossem achatadas. Com
    // folgas entre os círculos, 0,55 deixa o topo do monte perto de
    // [alturaPilha] (maior = bolinhas maiores e monte mais alto).
    const ocupacao = 0.55;
    final porBola = _area.width * alturaPilha * ocupacao / _total;
    return math.sqrt(porBola / math.pi);
  }

  void _criarCorpos() {
    final r = math.Random(24263);
    final medio = _raioMedio;
    _corpos
      ..clear()
      ..addAll(
        List.generate(_total, (i) {
          final raio = medio * (0.8 + r.nextDouble() * 0.4);
          final eExplosao = i < explosao;
          final inicio = eExplosao
              ? i * _intervaloExplosaoMs
              : 80 + r.nextDouble() * _janelaQuedaMs;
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
      final vx = c.sorteioV * 90;
      const vy = 700.0;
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
    final cursor = _cursor;
    _cursor = null;
    _assentou = false;
    _quieta = false;
    var passos = 0;
    while (!_assentou && passos < 2400) {
      _passoFisico();
      if (passos % 2 == 0) _conferirRepouso();
      passos++;
    }
    _assentou = salvo || _assentou;
    _quieta = true;
    _cursor = cursor;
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

    _repelirCursor();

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
          // Quique: devolve parte da velocidade de queda.
          final vy = c.y - c.py;
          c.y = chao - c.r;
          if (vy > _quiqueMinimo) c.py = c.y + vy * _quique;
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

  /// O cursor empurra para longe as bolinhas dentro do seu raio. Mexe só na
  /// posição atual: no Verlet isso vira velocidade, e elas saem disparadas.
  void _repelirCursor() {
    final p = _cursor;
    if (p == null) return;
    for (final c in _corpos) {
      if (!c.ativo) continue;
      final dx = c.x - p.dx, dy = c.y - p.dy;
      final alcance = _raioCursor + c.r;
      final d2 = dx * dx + dy * dy;
      if (d2 >= alcance * alcance) continue;
      final d = math.sqrt(d2);
      final empurrao = math.min((alcance - d) * _forcaCursor, _empurraoMaximo);
      if (d < 0.001) {
        c.y -= empurrao; // exatamente embaixo do cursor: sobe
      } else {
        c.x += dx / d * empurrao;
        c.y += dy / d * empurrao;
      }
    }
  }

  void _conferirRepouso() {
    if (!_assentou && _tempoMs >= _limiteMs) {
      _assentou = true;
      _quieta = true;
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
    if (_quadrosParados > 20) {
      _assentou = true;
      _quieta = true;
    }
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

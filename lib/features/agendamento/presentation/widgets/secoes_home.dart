import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/layout/estado_topo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'bola_tenis.dart';
import 'chuva_fisica.dart';

/// Seções da home abaixo da lista de quadras (Figma): "Sobre o BateBola",
/// "Encontre. Combine. Jogue." e a chamada final no fundo azul, que emenda
/// com o rodapé.
///
/// Coreografia (anotações do Figma):
/// 1. A bola gigante entra pela direita com quique quando a seção "Sobre"
///    fica ~30% visível (1,2 s).
/// 2. Na rolagem, desce pelo corredor direito, encolhe 100% → 62% → 16% e
///    gira, acompanhando o progresso até o fundo azul (vai e volta).
/// 3. Ao chegar no azul: pausa, encolhe 16% → 10% e some (uma vez só).
/// 4. Chuva de bolinhas com física (caem rápido, quicam, colidem e se
///    empilham; o mouse as empurra); as 6 primeiras saem de onde a bola sumiu.
/// 5. 120 ms depois do repouso, chamada + frase + CTA surgem (800 ms).
///
/// Telas pequenas: só entrada e chuva. Com "reduzir movimento" ligado, mostra
/// direto a composição final.
class SecoesHome extends StatefulWidget {
  const SecoesHome({super.key});

  @override
  State<SecoesHome> createState() => _SecoesHomeState();
}

class _SecoesHomeState extends State<SecoesHome> with TickerProviderStateMixin {
  final _chavePilha = GlobalKey();
  final _chaveVaga = GlobalKey();
  final _chaveSobre = GlobalKey();
  final _chaveChamada = GlobalKey();

  late final _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  // 150 ms de pausa + encolhendo e sumindo (o Figma tem 120 ms; ficou mais
  // lento, 450 ms, para a bola não "piscar" ao chegar).
  static const _msSumico = 600.0;
  static const _duracaoSumico = Duration(milliseconds: 600);
  late final _sumico = AnimationController(
    vsync: this,
    duration: _duracaoSumico,
  );
  // Chuva com física: as bolinhas caem, colidem e se acomodam num monte.
  final _chuva = SimulacaoChuva(alturaPilha: _alturaPilha);
  late final _relogioChuva = createTicker(_aoTiqueChuva);
  Duration _ultimoTique = Duration.zero;

  /// Momento em que o monte parou, para contar o respiro antes da frase.
  Duration? _assentouEm;
  bool _revelou = false;

  /// Respiro entre o fim da chuva e a frase (Figma: 120 ms).
  static const _respiro = Duration(milliseconds: 120);
  late final _revelacao = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final _revelacaoCurva = CurvedAnimation(
    parent: _revelacao,
    curve: Curves.easeOut,
  );

  ScrollPosition? _posicao;
  bool _chuvaDisparada = false;
  bool _semMovimento = false;

  @override
  void initState() {
    super.initState();
    _sumico.addStatusListener((s) {
      if (s == AnimationStatus.completed) _comecarChuva();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _verificarGatilhos());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final posicao = Scrollable.maybeOf(context)?.position;
    if (posicao != _posicao) {
      _posicao?.removeListener(_verificarGatilhos);
      _posicao = posicao?..addListener(_verificarGatilhos);
    }
    _semMovimento = MediaQuery.disableAnimationsOf(context);
    if (_semMovimento) {
      _chuvaDisparada = true;
      _entrada.value = 1;
      _sumico.value = 1;
      _chuva.assentarDireto();
      _revelacao.value = 1;
    }
  }

  @override
  void dispose() {
    _posicao?.removeListener(_verificarGatilhos);
    _entrada.dispose();
    _sumico.dispose();
    _relogioChuva.dispose();
    _chuva.dispose();
    _revelacaoCurva.dispose();
    _revelacao.dispose();
    super.dispose();
  }

  void _comecarChuva() {
    _chuva.comecar();
    _ultimoTique = Duration.zero;
    _relogioChuva.start();
  }

  /// Move a chuva a cada quadro. Quando o monte para, espera o respiro e
  /// revela a frase (sem timers: o próprio relógio conta o respiro).
  void _aoTiqueChuva(Duration agora) {
    final dt = agora - _ultimoTique;
    _ultimoTique = agora;
    _chuva.avancar(dt.inMicroseconds / 1000);
    if (!_chuva.assentou) return;
    if (!_revelou) {
      final assentouEm = _assentouEm ??= agora;
      if (agora - assentouEm >= _respiro) {
        _revelou = true;
        _revelacao.forward();
      }
    }
    // Monte quieto: o relógio descansa até o mouse mexer nas bolinhas.
    if (_revelou && _chuva.quieta) _relogioChuva.stop();
  }

  /// O mouse sobre a seção empurra as bolinhas; se o monte já estava quieto,
  /// religa o relógio.
  void _empurrarChuva(Offset? posicao) {
    if (_semMovimento || !_chuva.comecou) return;
    _chuva.empurrar(posicao);
    if (posicao != null && !_relogioChuva.isActive) {
      _ultimoTique = Duration.zero;
      _relogioChuva.start();
    }
  }

  /// Os botões levam à busca de quadras, no topo desta mesma página.
  void _irParaBusca() => _posicao?.animateTo(
    0,
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeInOut,
  );

  // ---- geometria ----------------------------------------------------------

  RenderBox? _caixa(GlobalKey k) {
    final r = k.currentContext?.findRenderObject();
    return r is RenderBox && r.attached && r.hasSize ? r : null;
  }

  RenderBox? get _janela {
    final ctx = Scrollable.maybeOf(context)?.context;
    final r = ctx?.findRenderObject();
    return r is RenderBox && r.hasSize ? r : null;
  }

  bool get _larga => MediaQuery.sizeOf(context).width >= Breakpoints.desktop;

  /// Topo de [k] em relação à área visível da rolagem.
  double? _topoNaJanela(GlobalKey k) {
    final caixa = _caixa(k);
    final janela = _janela;
    if (caixa == null || janela == null) return null;
    return caixa.localToGlobal(Offset.zero, ancestor: janela).dy;
  }

  /// Progresso do percurso da bola: 0 = repouso na seção "Sobre"; 1 = topo do
  /// fundo azul na metade da tela.
  double _progresso() {
    final janela = _janela;
    final topoSobre = _topoNaJanela(_chaveSobre);
    final topoChamada = _topoNaJanela(_chaveChamada);
    if (janela == null || topoSobre == null || topoChamada == null) return 0;
    final altura = janela.size.height;
    final inicio = altura * 0.2; // "Sobre" perto do topo da tela
    final fim = altura * 0.5; // fundo azul na metade da tela
    final distancia = (topoChamada - topoSobre) - (fim - inicio);
    if (distancia <= 0) return 1;
    return ((inicio - topoSobre) / distancia).clamp(0.0, 1.0);
  }

  void _verificarGatilhos() {
    if (!mounted || _semMovimento) return;
    final janela = _janela;
    final sobre = _caixa(_chaveSobre);
    final topoSobre = _topoNaJanela(_chaveSobre);
    final topoChamada = _topoNaJanela(_chaveChamada);
    if (janela == null ||
        sobre == null ||
        topoSobre == null ||
        topoChamada == null) {
      return;
    }
    final altura = janela.size.height;

    // 1. Entrada quando ~30% da seção "Sobre" estiver visível.
    final visivel = (altura - topoSobre) / sobre.size.height;
    if (_entrada.isDismissed && visivel >= 0.3) _entrada.forward();

    // 3 e 4. A chegada ao azul dispara a chuva uma única vez.
    if (!_chuvaDisparada) {
      final chegou = _larga ? _progresso() >= 1 : topoChamada <= altura * 0.6;
      if (chegou) {
        _chuvaDisparada = true;
        if (_entrada.isDismissed) _entrada.value = 1;
        _sumico.forward();
      }
    }
  }

  // ---- bola gigante -------------------------------------------------------

  static double _lerp(double a, double b, double t) =>
      a + (b - a) * t.clamp(0.0, 1.0);

  Widget _bolaGigante() {
    return AnimatedBuilder(
      // A bola acompanha a rolagem: só esta camada redesenha ao rolar.
      animation: Listenable.merge([_entrada, _sumico, ?_posicao]),
      builder: (context, _) {
        final pilha = _caixa(_chavePilha);
        final vaga = _caixa(_chaveVaga);
        final chamada = _caixa(_chaveChamada);
        if (pilha == null || vaga == null || chamada == null) {
          // Primeiro quadro: ainda sem medidas.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() {});
          });
          return const SizedBox.shrink();
        }
        if (_sumico.isCompleted || _entrada.isDismissed) {
          return const SizedBox.shrink();
        }

        final largura = pilha.size.width;
        final retVaga =
            vaga.localToGlobal(Offset.zero, ancestor: pilha) & vaga.size;
        final topoChamada = chamada
            .localToGlobal(Offset.zero, ancestor: pilha)
            .dy;
        final diametro = retVaga.width;

        // Percurso pela rolagem (só em telas largas). O progresso é suavizado
        // no tempo: a bola não acompanha cada tique da roda do mouse, ela
        // "alcança" a rolagem com calma, mudando de tamanho mais devagar.
        final alvo = _larga ? _progresso() : 0.0;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: alvo),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          builder: (context, p, _) => _posicionarBola(
            p: p,
            pilha: pilha,
            diametro: diametro,
            retVaga: retVaga,
            largura: largura,
            topoChamada: topoChamada,
          ),
        );
      },
    );
  }

  Widget _posicionarBola({
    required double p,
    required RenderBox pilha,
    required double diametro,
    required Rect retVaga,
    required double largura,
    required double topoChamada,
  }) {
    // 100% → 62% (primeiros 40% do percurso) → 16% (até 80%): mais
    // espaçado do que no Figma, que só mostra os pontos de chegada.
    var escala = p < 0.4
        ? _lerp(1, 0.62, Curves.easeInOut.transform(p / 0.4))
        : p < 0.8
        ? _lerp(0.62, 0.16, Curves.easeInOut.transform((p - 0.4) / 0.4))
        : 0.16;

    final repouso = retVaga.center;
    final corredor = largura - 32 - diametro * 0.16 / 2; // borda direita
    final chegada = Offset(largura * 0.896, topoChamada + 84); // 1290 × 84
    final x = p < 0.6
        ? _lerp(repouso.dx, corredor, Curves.easeInOut.transform(p / 0.6))
        : p < 0.85
        ? corredor
        : _lerp(corredor, chegada.dx, (p - 0.85) / 0.15);
    final y = _lerp(repouso.dy, chegada.dy, p);
    var rotacao = p * math.pi * 3;

    // Entrada: 300 px pela direita com giro até 0,72 s, encosta 18 px
    // abaixo, sobe 28 px e assenta em 1,2 s.
    final ms = _entrada.value * 1200;
    double dx = 0, dy = 0;
    if (ms < 720) {
      final k = Curves.easeOut.transform(ms / 720);
      dx = 300 * (1 - k);
      dy = 18 * k;
      rotacao += 0.9 * (1 - k);
    } else if (ms < 960) {
      dy = _lerp(18, -10, Curves.easeOut.transform((ms - 720) / 240));
    } else {
      dy = _lerp(-10, 0, Curves.easeIn.transform((ms - 960) / 240));
    }

    // Sumiço: pausa de 150 ms, depois 16% → 10% e some.
    var opacidade = 1.0;
    final msSumico = _sumico.value * _msSumico;
    if (msSumico > 150) {
      final k = (msSumico - 150) / (_msSumico - 150);
      escala = _lerp(0.16, 0.10, k);
      opacidade = 1 - k;
    }
    if (!_larga && _sumico.value > 0) opacidade = 1 - _sumico.value;

    final tamanho = diametro * escala;
    return Positioned(
      left: x + dx - tamanho / 2,
      top: y + dy - tamanho / 2,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            opacity: opacidade.clamp(0.0, 1.0),
            child: BolaGigante(tamanho: tamanho, rotacao: rotacao),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _chavePilha,
      clipBehavior: Clip.hardEdge,
      children: [
        Column(
          children: [
            KeyedSubtree(
              key: _chaveSobre,
              child: _SecaoSobre(
                chaveVaga: _chaveVaga,
                onEncontrarQuadra: _irParaBusca,
              ),
            ),
            const _SecaoPassos(),
            // Com a seção azul-escura encostada no cabeçalho, ele fica
            // azul-escuro também. Depois dela só vem o rodapé, que é da mesma
            // cor, então basta o topo da seção ter passado do cabeçalho.
            ObservadorNaRolagem(
              valor: EstadoTopo.fundoEscuro,
              calcular: (topo, base, altura) => topo <= 0.5,
              child: KeyedSubtree(
                key: _chaveChamada,
                child: _SecaoChamada(
                  chuva: _chuva,
                  revelacao: _revelacaoCurva,
                  onReservar: _irParaBusca,
                  onMouse: _empurrarChuva,
                ),
              ),
            ),
          ],
        ),
        _bolaGigante(),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Peças comuns
// ---------------------------------------------------------------------------

/// Largura de conteúdo e margens das seções.
class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.child, this.vertical = 0});

  final Widget child;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    final larga = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: Breakpoints.contentMaxWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: larga ? 48 : 20,
            vertical: vertical,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Botão azul do tamanho do texto (os do tema ocupam a largura toda).
class _BotaoCompacto extends StatelessWidget {
  const _BotaoCompacto({required this.rotulo, required this.onPressed});

  final String rotulo;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: Text(rotulo),
  );
}

TextStyle _texto(
  double tamanho, {
  FontWeight peso = FontWeight.w400,
  Color cor = AppColors.textPrimary,
  double? altura,
  bool alternates = false,
  double? espacamento,
}) => TextStyle(
  fontFamily: alternates
      ? AppTypography.fontFamilyAlternates
      : AppTypography.fontFamily,
  fontSize: tamanho,
  fontWeight: peso,
  color: cor,
  height: altura,
  letterSpacing: espacamento,
);

// ---------------------------------------------------------------------------
// Sobre o BateBola
// ---------------------------------------------------------------------------

/// [chaveVaga] marca o espaço onde a bola gigante repousa; a bola é desenhada
/// por cima, pela camada de animação.
class _SecaoSobre extends StatelessWidget {
  const _SecaoSobre({required this.chaveVaga, required this.onEncontrarQuadra});

  final GlobalKey chaveVaga;
  final VoidCallback onEncontrarQuadra;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final larga = largura >= Breakpoints.desktop;
    final tamanhoBola = larga ? (largura * 0.28).clamp(300.0, 420.0) : 200.0;

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SOBRE O BATEBOLA',
          style: _texto(
            11,
            peso: FontWeight.w700,
            cor: AppColors.primary,
            espacamento: 0.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'O próximo jogo\ncomeça com um “bora?”.',
          style: _texto(
            larga ? 40 : 30,
            peso: FontWeight.w700,
            cor: AppColors.textStrong,
            altura: 1.15,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'O BateBola é um site para encontrar quadras de tênis, consultar '
          'horários e reservar sua próxima partida.',
          style: _texto(15, cor: AppColors.textPrimary, altura: 1.55),
        ),
        const SizedBox(height: 16),
        Text(
          'Você escolhe onde e quando jogar. Depois, é chamar os amigos, '
          'combinar o encontro e aproveitar uma hora juntos dentro da quadra.',
          style: _texto(13.5, cor: AppColors.textSecondary, altura: 1.6),
        ),
        const SizedBox(height: 24),
        _BotaoCompacto(
          rotulo: 'Encontrar uma quadra',
          onPressed: onEncontrarQuadra,
        ),
      ],
    );

    final vaga = SizedBox(
      key: chaveVaga,
      width: tamanhoBola,
      height: tamanhoBola,
    );

    return _Conteudo(
      vertical: larga ? 96 : 56,
      child: larga
          ? Row(
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: textos,
                  ),
                ),
                const SizedBox(width: 48),
                vaga,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                textos,
                const SizedBox(height: 32),
                Align(alignment: Alignment.centerRight, child: vaga),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Encontre. Combine. Jogue.
// ---------------------------------------------------------------------------

class _SecaoPassos extends StatelessWidget {
  const _SecaoPassos();

  static const _passos = [
    (
      '01',
      'Encontre sua quadra',
      'Explore as quadras e veja os horários disponíveis para o dia que '
          'funciona para você.',
    ),
    (
      '02',
      'Combine com a turma',
      'Chame os amigos e transforme a vontade de jogar em um encontro de '
          'verdade.',
    ),
    (
      '03',
      'Reserve e vá jogar',
      'Garanta uma hora de quadra com nome e telefone, sem precisar criar '
          'uma conta.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final larga = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;

    Widget passo((String, String, String) p) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p.$1,
          style: _texto(15, peso: FontWeight.w700, cor: AppColors.primary),
        ),
        const SizedBox(height: 14),
        Text(
          p.$2,
          style: _texto(16, peso: FontWeight.w700, cor: AppColors.textStrong),
        ),
        const SizedBox(height: 10),
        Text(
          p.$3,
          style: _texto(12.5, cor: AppColors.textSecondary, altura: 1.55),
        ),
      ],
    );

    return _Conteudo(
      vertical: larga ? 48 : 32,
      child: Padding(
        padding: EdgeInsets.only(bottom: larga ? 48 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Encontre. Combine. Jogue.',
              style: _texto(
                larga ? 28 : 24,
                peso: FontWeight.w600,
                cor: AppColors.textStrong,
                alternates: true,
              ),
            ),
            const SizedBox(height: 32),
            if (larga)
              Padding(
                // Corredor livre à direita para o percurso da bola.
                padding: const EdgeInsets.only(right: 96),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, p) in _passos.indexed) ...[
                      if (i > 0) const SizedBox(width: 32),
                      Expanded(child: passo(p)),
                    ],
                  ],
                ),
              )
            else
              for (final p in _passos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: passo(p),
                ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chamada final + chuva de bolinhas
// ---------------------------------------------------------------------------

/// Faixa onde as bolinhas se acomodam, abaixo do botão.
const double _alturaPilha = 230;

/// Ponto (na seção) de onde saem as 6 primeiras bolinhas: onde a bola
/// gigante some. Figma: x=1290/1440, y=84.
Offset _origemChuva(Size secao) => Offset(secao.width * 0.896, 84);

class _SecaoChamada extends StatelessWidget {
  const _SecaoChamada({
    required this.chuva,
    required this.revelacao,
    required this.onReservar,
    required this.onMouse,
  });

  final SimulacaoChuva chuva;
  final Animation<double> revelacao;
  final VoidCallback onReservar;

  /// Posição do mouse sobre a seção (nulo ao sair), para empurrar as bolinhas.
  final ValueChanged<Offset?> onMouse;

  @override
  Widget build(BuildContext context) {
    final larga = MediaQuery.sizeOf(context).width >= Breakpoints.desktop;
    final manchete = _texto(
      larga ? 44 : 32,
      peso: FontWeight.w700,
      cor: Colors.white,
      altura: 1.15,
      alternates: true,
    );

    final conteudo = _Conteudo(
      child: Padding(
        padding: EdgeInsets.only(top: larga ? 88 : 64),
        child: Column(
          children: [
            Text(
              'O PRÓXIMO ENCONTRO TEM LUGAR MARCADO.',
              textAlign: TextAlign.center,
              style: _texto(
                10,
                peso: FontWeight.w700,
                cor: Colors.white,
                espacamento: 0.6,
              ),
            ),
            const SizedBox(height: 20),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Menos '),
                  TextSpan(
                    text: 'vamos marcar.',
                    style: manchete.copyWith(color: AppColors.primaryHover),
                  ),
                  const TextSpan(text: '\nMais '),
                  TextSpan(
                    text: 'bora jogar.',
                    style: manchete.copyWith(color: AppColors.ball),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: manchete,
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                'Encontre uma quadra, chame os amigos e leve a conversa para '
                'dentro das linhas.',
                textAlign: TextAlign.center,
                style: _texto(14, cor: Colors.white, altura: 1.55),
              ),
            ),
            const SizedBox(height: 24),
            _BotaoCompacto(
              rotulo: 'Reservar próximo jogo',
              onPressed: onReservar,
            ),
          ],
        ),
      ),
    );

    return ColoredBox(
      color: AppColors.navy,
      child: Stack(
        children: [
          Column(
            children: [
              // Conjunto inteiro: opacidade 0 → 1 e subida de 28 px.
              AnimatedBuilder(
                animation: revelacao,
                builder: (context, child) => Opacity(
                  opacity: revelacao.value,
                  child: Transform.translate(
                    offset: Offset(0, 28 * (1 - revelacao.value)),
                    child: child,
                  ),
                ),
                child: conteudo,
              ),
              const SizedBox(height: _alturaPilha + 24),
            ],
          ),
          Positioned.fill(
            // Não bloqueia cliques: só acompanha o cursor (opaque: false).
            child: MouseRegion(
              opaque: false,
              onHover: (e) => onMouse(e.localPosition),
              onExit: (_) => onMouse(null),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  // As bolinhas entram por cima da seção azul, não sobre o
                  // branco.
                  child: ClipRect(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: PintorChuva(chuva, _origemChuva),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

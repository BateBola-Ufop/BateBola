import 'package:material_ui/material_ui.dart';

/// Um valor do cabeçalho informado por um widget da página. Só o widget que
/// informou por último pode limpá-lo: assim, ao trocar de tela, a página que
/// sai não apaga o que a página nova acabou de informar.
class ValorDoTopo extends ChangeNotifier {
  Object? _dono;
  bool? _valor;

  /// `null` quando nenhuma página informou nada.
  bool? get valor => _valor;

  void informar(Object dono, bool valor) {
    if (identical(_dono, dono) && _valor == valor) return;
    _dono = dono;
    _valor = valor;
    notifyListeners();
  }

  /// Chamado no `dispose`: limpa na hora, mas só avisa depois do quadro,
  /// porque durante a desmontagem a árvore não pode ser reconstruída.
  void liberar(Object dono) {
    if (!identical(_dono, dono)) return;
    _dono = null;
    _valor = null;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => notifyListeners())
      ..scheduleFrame();
  }
}

/// O que o conteúdo da página informa ao cabeçalho fixo.
abstract final class EstadoTopo {
  /// Os filtros de quadras da página estão visíveis: a busca do topo some.
  static final filtrosVisiveis = ValorDoTopo();

  /// Uma seção azul-escura está encostada no cabeçalho: ele fica azul-escuro
  /// também, sem faixa branca entre os dois.
  static final fundoEscuro = ValorDoTopo();
}

/// Mede a posição de [child] na área visível da rolagem (que começa logo
/// abaixo do cabeçalho fixo) e a informa a [valor], via [calcular], a cada
/// rolagem e depois de cada montagem.
class ObservadorNaRolagem extends StatefulWidget {
  const ObservadorNaRolagem({
    super.key,
    required this.valor,
    required this.calcular,
    required this.child,
  });

  final ValorDoTopo valor;

  /// Recebe o topo e a base de [child] relativos ao topo da área visível e a
  /// altura dela; devolve o valor a informar.
  final bool Function(double topo, double base, double alturaVisivel) calcular;

  final Widget child;

  @override
  State<ObservadorNaRolagem> createState() => _ObservadorNaRolagemState();
}

class _ObservadorNaRolagemState extends State<ObservadorNaRolagem> {
  final _chave = GlobalKey();
  ScrollPosition? _posicao;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final posicao = Scrollable.maybeOf(context)?.position;
    if (posicao != _posicao) {
      _posicao?.removeListener(_medir);
      _posicao = posicao?..addListener(_medir);
    }
  }

  @override
  void dispose() {
    _posicao?.removeListener(_medir);
    widget.valor.liberar(this);
    super.dispose();
  }

  void _medir() {
    if (!mounted) return;
    final caixa = _chave.currentContext?.findRenderObject() as RenderBox?;
    final area =
        Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (caixa == null || area == null || !caixa.attached || !area.attached) {
      return;
    }
    final topoArea = area.localToGlobal(Offset.zero).dy;
    final topo = caixa.localToGlobal(Offset.zero).dy - topoArea;
    widget.valor.informar(
      this,
      widget.calcular(topo, topo + caixa.size.height, area.size.height),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mede depois de montar (abertura da tela, mudança de tamanho...).
    WidgetsBinding.instance.addPostFrameCallback((_) => _medir());
    return KeyedSubtree(key: _chave, child: widget.child);
  }
}

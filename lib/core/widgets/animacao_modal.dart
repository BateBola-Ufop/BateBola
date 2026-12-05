import 'package:material_ui/material_ui.dart';

/// De onde o modal aparece.
enum EntradaModal {
  /// Janela no centro (Alert Box, Modal Sheet): surge crescendo um pouco.
  centro,

  /// Painel preso ao topo (Modal de busca): desce um pouco ao surgir.
  topo,
}

/// Duração da animação (entrada e saída).
const duracaoModal = Duration(milliseconds: 260);

/// Abre um modal com a animação padrão do app: o fundo escurece aos poucos e
/// a janela aparece com fade, crescendo de 94% (centro) ou descendo 24 px
/// (topo). Ao fechar, faz o caminho inverso, com uma curva mais rápida.
///
/// Com "reduzir movimento" ligado no aparelho, só o fade é usado.
Future<T?> mostrarModalAnimado<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  EntradaModal entrada = EntradaModal.centro,
  bool barrierDismissible = true,
  String? barrierLabel,
  Color barrierColor = Colors.black54,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel:
        barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: barrierColor,
    transitionDuration: duracaoModal,
    // Como no showDialog, a janela não fica embaixo da barra do sistema.
    pageBuilder: (contexto, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (contexto, animacao, _, child) =>
        TransicaoModal(animacao: animacao, entrada: entrada, child: child),
  );
}

/// Transição dos modais, separada para poder ser testada e reaproveitada.
class TransicaoModal extends StatelessWidget {
  const TransicaoModal({
    super.key,
    required this.animacao,
    required this.entrada,
    required this.child,
  });

  final Animation<double> animacao;
  final EntradaModal entrada;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curva = CurvedAnimation(
      parent: animacao,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final opacidade = FadeTransition(opacity: curva, child: child);

    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return opacidade;
    }

    return switch (entrada) {
      EntradaModal.centro => ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(curva),
        child: opacidade,
      ),
      EntradaModal.topo => AnimatedBuilder(
        animation: curva,
        builder: (context, filho) => Transform.translate(
          offset: Offset(0, -24 * (1 - curva.value)),
          child: filho,
        ),
        child: opacidade,
      ),
    };
  }
}

/// Larguras de referência do layout.
///
/// O app precisa funcionar de 360 px (celular) a 1440 px (computador).
class Breakpoints {
  Breakpoints._();

  /// Menor largura suportada (celular).
  static const double mobileMin = 360;

  /// A partir desta largura o menu fica no topo; abaixo, vira gaveta.
  static const double desktop = 900;

  /// Largura máxima do conteúdo, que fica centralizado em telas grandes.
  static const double contentMaxWidth = 1200;
}

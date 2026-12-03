/// Formatação de valores para exibição.
class Formatters {
  Formatters._();

  /// Data no formato dd/MM/aaaa. A T61 pode trocar por `intl` (pt-BR).
  static String date(DateTime? value) {
    if (value == null) return '';
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}

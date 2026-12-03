import 'package:intl/intl.dart';

/// Formatação de valores para exibição, sempre em português do Brasil.
class Formatters {
  Formatters._();

  static const _locale = 'pt_BR';

  /// Data no formato dd/MM/aaaa, por exemplo 02/12/2026.
  ///
  /// Não depende de inicialização do `intl`.
  static String date(DateTime? value) {
    if (value == null) return '';
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }

  /// Data por extenso, por exemplo "quarta-feira, 2 de dezembro de 2026".
  ///
  /// Precisa de `initializeDateFormatting('pt_BR')` antes (feito no `main`).
  static String dateLong(DateTime? value) {
    if (value == null) return '';
    return DateFormat("EEEE, d 'de' MMMM 'de' y", _locale).format(value);
  }
}

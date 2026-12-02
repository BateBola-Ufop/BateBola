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

  /// Telefone com DDD, só dígitos, no padrão fixo `(00) 0000-0000` (10
  /// dígitos) ou celular `(00) 00000-0000` (11 dígitos).
  static String phone(String digitos) {
    if (digitos.length == 11) {
      return '(${digitos.substring(0, 2)}) '
          '${digitos.substring(2, 7)}-${digitos.substring(7)}';
    }
    if (digitos.length == 10) {
      return '(${digitos.substring(0, 2)}) '
          '${digitos.substring(2, 6)}-${digitos.substring(6)}';
    }
    return digitos;
  }
}

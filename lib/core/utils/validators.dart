/// Validadores dos campos de formulário. Retornam a mensagem de erro, ou
/// `null` quando o valor é válido.
class Validators {
  Validators._();

  static String? required(
    String? value, {
    String message = 'Campo obrigatório',
  }) => (value == null || value.trim().isEmpty) ? message : null;

  /// Remove tudo que não for dígito (útil para guardar o telefone padronizado).
  static String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

  /// Celular com DDD: 11 dígitos, como na máscara (00) 00000-0000.
  static String? phone(String? value) {
    if (required(value) != null) return 'Informe o telefone';
    return onlyDigits(value!).length == 11
        ? null
        : 'Telefone inválido. Use o DDD e 9 dígitos';
  }
}

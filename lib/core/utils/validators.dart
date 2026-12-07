/// Validadores dos campos de formulário. Retornam a mensagem de erro, ou
/// `null` quando o valor é válido. As regras de nome e telefone são as mesmas
/// do banco (docs/db/schema_bate_bola.md, tabela `agendamentos`).
class Validators {
  Validators._();

  static String? required(
    String? value, {
    String message = 'Campo obrigatório',
  }) => (value == null || value.trim().isEmpty) ? message : null;

  /// Remove tudo que não for dígito (útil para guardar o telefone padronizado).
  static String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

  /// Nome completo: de 5 a 120 caracteres e ao menos um espaço (nome e
  /// sobrenome).
  static String? nomeCompleto(String? value) {
    final nome = value?.trim() ?? '';
    if (nome.isEmpty) return 'Informe seu nome completo';
    if (nome.length < 5 || !nome.contains(' ')) {
      return 'Informe nome e sobrenome';
    }
    if (nome.length > 120) return 'O nome pode ter no máximo 120 caracteres';
    return null;
  }

  /// Nome completo do proprietário, limitado ao tamanho da coluna do perfil.
  static String? nomeCompletoProprietario(String? value) {
    final erro = nomeCompleto(value);
    if (erro != null) return erro;
    return value!.trim().length <= 80
        ? null
        : 'O nome pode ter no máximo 80 caracteres';
  }

  /// Telefone com DDD: 10 dígitos (fixo) ou 11 (celular).
  static String? phone(String? value) {
    if (required(value) != null) return 'Informe o telefone';
    final digitos = onlyDigits(value!).length;
    return (digitos == 10 || digitos == 11)
        ? null
        : 'Informe um telefone válido, com DDD';
  }
}

/// Regras de agendamento que o banco pode recusar.
///
/// Os códigos são os do campo `details` do erro do banco
/// (docs/db/schema_bate_bola.md, seção 3).
enum CodigoErroAgendamento {
  dadosObrigatorios('DADOS_OBRIGATORIOS'),
  quadraIndisponivel('QUADRA_INDISPONIVEL'),
  quadraBloqueadaData('QUADRA_BLOQUEADA_DATA'),
  foraDaDisponibilidade('FORA_DA_DISPONIBILIDADE'),
  horarioPassado('HORARIO_PASSADO'),
  horizonteExcedido('HORIZONTE_EXCEDIDO'),
  limiteDiario('LIMITE_DIARIO'),
  horarioOcupado('HORARIO_OCUPADO'),

  // Convite da reserva (`entrar_no_convite`).
  conviteInvalido('CONVITE_INVALIDO'),
  conviteEncerrado('CONVITE_ENCERRADO'),
  conviteLotado('CONVITE_LOTADO'),
  jaConfirmado('JA_CONFIRMADO'),

  /// Falha de rede ou erro inesperado: não vem do banco, é do aplicativo.
  semConexao('SEM_CONEXAO');

  const CodigoErroAgendamento(this.codigoBanco);

  final String codigoBanco;

  /// Converte o texto de `PostgrestException.details`; `null` se não reconhecer.
  static CodigoErroAgendamento? doBanco(String? detalhes) {
    for (final codigo in values) {
      if (codigo.codigoBanco == detalhes) return codigo;
    }
    return null;
  }
}

/// Erro de regra de negócio ao agendar. A [mensagem] já está em português.
class AgendamentoException implements Exception {
  const AgendamentoException(this.codigo, this.mensagem);

  final CodigoErroAgendamento codigo;
  final String mensagem;

  @override
  String toString() => 'AgendamentoException(${codigo.codigoBanco}): $mensagem';
}

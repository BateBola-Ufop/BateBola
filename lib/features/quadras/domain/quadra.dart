/// Janela de funcionamento de uma quadra em um dia da semana.
class JanelaFuncionamento {
  const JanelaFuncionamento({
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFim,
  });

  /// 0 = domingo até 6 = sábado (mesma convenção de `DateTime.weekday % 7`).
  final int diaSemana;

  final int horaInicio;

  /// Exclusiva: horaFim 18 libera o horário até as 17h.
  final int horaFim;
}

/// Quadra de tênis cadastrada pelo proprietário.
class Quadra {
  const Quadra({
    required this.id,
    required this.nome,
    required this.descricao,
    this.ativa = true,
    this.janelas = const [],
  });

  final String id;
  final String nome;
  final String descricao;

  /// Quadras desativadas não aparecem para o cliente.
  final bool ativa;

  /// Horários de funcionamento por dia da semana. Só os horários dentro de
  /// uma dessas janelas podem ser reservados (T23).
  final List<JanelaFuncionamento> janelas;
}

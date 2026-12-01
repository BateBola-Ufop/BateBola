import '../../quadras/domain/quadra.dart';

/// Texto do início de um horário, por exemplo 08:00.
String rotuloInicio(int hora) => '${hora.toString().padLeft(2, '0')}:00';

/// Horário escolhido pelo cliente, ainda sem os dados de contato.
class HorarioEscolhido {
  const HorarioEscolhido({
    required this.quadra,
    required this.data,
    required this.hora,
  });

  final Quadra quadra;
  final DateTime data;

  /// Hora inteira (0 a 23). Todo horário dura 1 hora cheia (decisão #7).
  final int hora;

  /// Por exemplo: 08:00 às 09:00.
  String get rotulo => '${rotuloInicio(hora)} às ${rotuloInicio(hora + 1)}';
}

/// Reserva confirmada (uma linha de `agendamentos` no banco).
class Reserva {
  const Reserva({
    required this.id,
    required this.horario,
    required this.nomeCliente,
    required this.telefone,
  });

  final String id;
  final HorarioEscolhido horario;
  final String nomeCliente;

  /// Só dígitos, com DDD (sem o código do país).
  final String telefone;
}

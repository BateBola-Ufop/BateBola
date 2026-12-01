import '../enum/enum_dia_semana.dart';

class Disponibilidade {
  const Disponibilidade({
    this.id, // null enquanto não foi salva
    required this.quadraId,
    required this.diaSemana,
    required this.horaInicio, // 0 a 23
    required this.horaFim, // 1 a 24, exclusiva
  })  : assert(horaInicio >= 0 && horaInicio <= 23),
        assert(horaFim >= 1 && horaFim <= 24),
        assert(horaFim > horaInicio);

  final String? id;
  final String quadraId;
  final DiaSemana diaSemana;
  final int horaInicio;
  final int horaFim;

  // (ex.: 8 a 12 -> 8, 9, 10, 11).
  List<int> get horas => [for (var h = horaInicio; h < horaFim; h++) h];

  factory Disponibilidade.fromJson(Map<String, dynamic> json) => Disponibilidade(
        id: json['id'] as String,
        quadraId: json['quadra_id'] as String,
        diaSemana: DiaSemana.deValor(json['dia_semana'] as int),
        horaInicio: json['hora_inicio'] as int,
        horaFim: json['hora_fim'] as int,
      );

  Map<String, dynamic> toJson() => {
        'quadra_id': quadraId,
        'dia_semana': diaSemana.valor,
        'hora_inicio': horaInicio,
        'hora_fim': horaFim,
      };
}
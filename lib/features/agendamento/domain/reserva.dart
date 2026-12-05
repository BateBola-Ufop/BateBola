import 'dart:math';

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
    this.codigo = '',
  });

  final String id;
  final HorarioEscolhido horario;
  final String nomeCliente;

  /// Só dígitos, com DDD (sem o código do país).
  final String telefone;

  /// Código de 6 caracteres que, com o telefone, permite consultar a reserva
  /// sem login (Minhas reservas, mudança #121). Vazio em reservas antigas.
  final String codigo;

  /// Converte para guardar no navegador (Minhas reservas neste aparelho).
  Map<String, Object?> paraJson() => {
    'id': id,
    'codigo': codigo,
    'quadraId': horario.quadra.id,
    'quadraNome': horario.quadra.nome,
    'quadraDescricao': horario.quadra.descricao,
    'nomeEspaco': horario.quadra.nomeEspaco,
    'fotoUrl': horario.quadra.fotoUrl,
    'data':
        '${horario.data.year.toString().padLeft(4, '0')}-'
        '${horario.data.month.toString().padLeft(2, '0')}-'
        '${horario.data.day.toString().padLeft(2, '0')}',
    'hora': horario.hora,
    'nomeCliente': nomeCliente,
    'telefone': telefone,
  };

  /// Lê o que [paraJson] gravou; devolve `null` se o formato não bater.
  static Reserva? deJson(Object? json) {
    if (json is! Map) return null;
    try {
      final data = DateTime.parse(json['data'] as String);
      return Reserva(
        id: json['id'] as String,
        codigo: (json['codigo'] as String?) ?? '',
        horario: HorarioEscolhido(
          quadra: Quadra(
            id: json['quadraId'] as String,
            nome: json['quadraNome'] as String,
            descricao: (json['quadraDescricao'] as String?) ?? '',
            nomeEspaco: (json['nomeEspaco'] as String?) ?? '',
            fotoUrl: json['fotoUrl'] as String?,
          ),
          data: DateTime(data.year, data.month, data.day),
          hora: (json['hora'] as num).toInt(),
        ),
        nomeCliente: json['nomeCliente'] as String,
        telefone: json['telefone'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Símbolos do código da reserva: sem 0/O e 1/I/L, que se confundem (o mesmo
/// alfabeto da função `gerar_codigo_reserva` do banco).
const alfabetoCodigoReserva = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// Código digitado pela pessoa, em maiúsculas e sem espaços ou traços.
String normalizarCodigoReserva(String codigo) =>
    codigo.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Código novo, aleatório (usado nos dados simulados; no Supabase quem gera
/// é o banco).
String gerarCodigoReserva([Random? aleatorio]) {
  final r = aleatorio ?? Random.secure();
  return [
    for (var i = 0; i < 6; i++)
      alfabetoCodigoReserva[r.nextInt(alfabetoCodigoReserva.length)],
  ].join();
}

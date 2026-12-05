import '../../agendamento/domain/reserva.dart';
import '../../quadras/domain/quadra.dart';

/// Números da visão geral do proprietário, calculados a partir das
/// reservas de um período.
class ResumoLocacoes {
  ResumoLocacoes(List<Reserva> reservas)
    : total = reservas.length,
      clientes = {for (final r in reservas) r.telefone}.length,
      porDiaDaSemana = _contar(reservas, (r) => r.horario.data.weekday % 7),
      porHora = _contar(reservas, (r) => r.horario.hora),
      porQuadra = _contar(reservas, (r) => r.horario.quadra.nome),
      porMes = _contar(reservas, (r) => r.horario.data.month);

  final int total;

  /// Clientes diferentes, contados pelo telefone.
  final int clientes;

  /// Chave 0 = domingo ... 6 = sábado (mesma convenção do banco).
  final Map<int, int> porDiaDaSemana;
  final Map<int, int> porHora;
  final Map<String, int> porQuadra;

  /// Chave 1 = janeiro ... 12 = dezembro.
  final Map<int, int> porMes;

  /// Hora com mais locações (a mais cedo em caso de empate), ou `null`.
  int? get horaMaisProcurada => _maior(porHora);

  /// Quadra com mais locações (a primeira em ordem alfabética no empate).
  String? get quadraMaisReservada => _maior(porQuadra);

  static Map<K, int> _contar<K>(
    List<Reserva> reservas,
    K Function(Reserva) chave,
  ) {
    final contagem = <K, int>{};
    for (final reserva in reservas) {
      final k = chave(reserva);
      contagem[k] = (contagem[k] ?? 0) + 1;
    }
    return contagem;
  }

  static K? _maior<K extends Comparable<Object>>(Map<K, int> contagem) {
    K? melhor;
    for (final MapEntry(:key, :value) in contagem.entries) {
      final atual = melhor == null ? null : contagem[melhor];
      if (atual == null ||
          value > atual ||
          (value == atual && key.compareTo(melhor!) < 0)) {
        melhor = key;
      }
    }
    return melhor;
  }
}

/// Horas que as [quadras] ativas oferecem para reserva no [ano] inteiro,
/// somando as janelas de funcionamento de cada dia (base da taxa de
/// ocupação da visão geral).
int horasDisponiveisNoAno(List<Quadra> quadras, int ano) {
  final porDia = List<int>.filled(7, 0);
  for (final quadra in quadras) {
    if (!quadra.ativa) continue;
    for (final janela in quadra.janelas) {
      porDia[janela.diaSemana] += janela.horaFim - janela.horaInicio;
    }
  }
  var total = 0;
  for (
    var dia = DateTime(ano);
    dia.year == ano;
    dia = DateTime(dia.year, dia.month, dia.day + 1)
  ) {
    total += porDia[dia.weekday % 7];
  }
  return total;
}

import '../../quadras/domain/quadra.dart';

/// Dados de exemplo das telas do cliente (T62).
///
/// TODO(back-end): trocar por dados reais quando a camada de acesso aos dados
/// estiver pronta. As telas só usam os métodos desta classe.
class DadosSimulados {
  DadosSimulados._();

  static const quadras = [
    Quadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: 'Saibro, coberta e com iluminação noturna',
    ),
    Quadra(id: '2', nome: 'Quadra 2', descricao: 'Piso rápido, descoberta'),
    Quadra(id: '3', nome: 'Quadra 3', descricao: 'Em manutenção', ativa: false),
  ];

  static const primeiraHora = 8;

  /// O último horário começa às 21h e termina às 22h.
  static const ultimaHora = 21;

  /// Só as quadras ativas aparecem para o cliente.
  static List<Quadra> quadrasAtivas() => [
    for (final quadra in quadras)
      if (quadra.ativa) quadra,
  ];

  static Quadra? quadraPorId(String id) {
    for (final quadra in quadras) {
      if (quadra.id == id) return quadra;
    }
    return null;
  }

  /// Domingo as quadras ficam fechadas (sem horários).
  static bool estaAberto(DateTime data) => data.weekday != DateTime.sunday;

  /// Primeiro dia com horários, a partir de [dia] (inclusive).
  static DateTime primeiroDiaAberto(DateTime dia) {
    var atual = DateTime(dia.year, dia.month, dia.day);
    while (!estaAberto(atual)) {
      atual = DateTime(atual.year, atual.month, atual.day + 1);
    }
    return atual;
  }

  /// Horas livres (início de cada horário de 1 hora) da quadra na data.
  static List<int> horariosLivres(Quadra quadra, DateTime data) {
    if (!estaAberto(data)) return const [];
    return [
      for (var hora = primeiraHora; hora <= ultimaHora; hora++)
        if (!_ocupado(quadra, data, hora)) hora,
    ];
  }

  // Ocupação de exemplo: varia por quadra e por dia; o primeiro horário do
  // dia fica sempre livre.
  static bool _ocupado(Quadra quadra, DateTime data, int hora) {
    if (hora == primeiraHora) return false;
    return (hora + data.day + quadra.id.codeUnitAt(0)) % 3 == 0;
  }
}

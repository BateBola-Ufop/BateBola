import '../../quadras/domain/quadra.dart';

/// Horário de seg. a sáb., 8h às 22h, usado nas quadras de exemplo.
const _janelasPadrao = [
  JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 22),
  JanelaFuncionamento(diaSemana: 2, horaInicio: 8, horaFim: 22),
  JanelaFuncionamento(diaSemana: 3, horaInicio: 8, horaFim: 22),
  JanelaFuncionamento(diaSemana: 4, horaInicio: 8, horaFim: 22),
  JanelaFuncionamento(diaSemana: 5, horaInicio: 8, horaFim: 22),
  JanelaFuncionamento(diaSemana: 6, horaInicio: 8, horaFim: 22),
];

const _quadrasSemente = [
  Quadra(
    id: '1',
    nome: 'Quadra 1',
    descricao: 'Saibro, coberta e com iluminação noturna',
    janelas: _janelasPadrao,
  ),
  Quadra(
    id: '2',
    nome: 'Quadra 2',
    descricao: 'Piso rápido, descoberta',
    janelas: _janelasPadrao,
  ),
  Quadra(
    id: '3',
    nome: 'Quadra 3',
    descricao: 'Em manutenção',
    ativa: false,
    janelas: _janelasPadrao,
  ),
];

/// Dados de exemplo das telas do cliente (T62) e do painel do proprietário
/// (T20, T21, T23).
///
/// TODO(back-end): trocar por dados reais quando a camada de acesso aos dados
/// estiver pronta. As telas só usam os métodos desta classe.
class DadosSimulados {
  DadosSimulados._();

  static List<Quadra> _quadras = List.of(_quadrasSemente);
  static int _contador = _quadrasSemente.length;

  /// Volta ao estado inicial (só para testes).
  static void reiniciar() {
    _quadras = List.of(_quadrasSemente);
    _contador = _quadrasSemente.length;
  }

  /// Todas as quadras, ativas ou não (para o painel do proprietário).
  static List<Quadra> todasQuadras() => List.unmodifiable(_quadras);

  /// Só as quadras ativas aparecem para o cliente.
  static List<Quadra> quadrasAtivas() => [
    for (final quadra in _quadras)
      if (quadra.ativa) quadra,
  ];

  static Quadra? quadraPorId(String id) {
    for (final quadra in _quadras) {
      if (quadra.id == id) return quadra;
    }
    return null;
  }

  /// Cadastra uma quadra nova (T21). Começa ativa.
  static Quadra cadastrarQuadra({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) {
    final quadra = Quadra(
      id: '${++_contador}',
      nome: nome,
      descricao: descricao,
      janelas: janelas,
    );
    _quadras.add(quadra);
    return quadra;
  }

  /// Edita nome, descrição e horários de uma quadra existente (T21, T23).
  static Quadra editarQuadra({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) {
    final indice = _quadras.indexWhere((quadra) => quadra.id == id);
    final atual = _quadras[indice];
    final editada = Quadra(
      id: atual.id,
      nome: nome,
      descricao: descricao,
      ativa: atual.ativa,
      janelas: janelas,
    );
    _quadras[indice] = editada;
    return editada;
  }

  /// Ativa ou desativa uma quadra (T22). Quadras desativadas somem da lista
  /// do cliente; as reservas já feitas não são alteradas.
  static Quadra alterarSituacao({required String id, required bool ativa}) {
    final indice = _quadras.indexWhere((quadra) => quadra.id == id);
    final atual = _quadras[indice];
    final alterada = Quadra(
      id: atual.id,
      nome: atual.nome,
      descricao: atual.descricao,
      ativa: ativa,
      janelas: atual.janelas,
    );
    _quadras[indice] = alterada;
    return alterada;
  }

  /// Horas livres (início de cada horário de 1 hora) da quadra na data.
  static List<int> horariosLivres(Quadra quadra, DateTime data) => [
    for (final hora in _horasDeFuncionamento(quadra, data))
      if (!_ocupado(quadra, data, hora)) hora,
  ];

  static List<int> _horasDeFuncionamento(Quadra quadra, DateTime data) {
    final diaSemana = data.weekday % 7;
    return [
      for (final janela in quadra.janelas)
        if (janela.diaSemana == diaSemana)
          for (var hora = janela.horaInicio; hora < janela.horaFim; hora++)
            hora,
    ];
  }

  // Ocupação de exemplo: varia por quadra e por dia; o primeiro horário do
  // dia fica sempre livre.
  static bool _ocupado(Quadra quadra, DateTime data, int hora) {
    final horas = _horasDeFuncionamento(quadra, data);
    if (horas.isNotEmpty && hora == horas.first) return false;
    return (hora + data.day + quadra.id.codeUnitAt(0)) % 3 == 0;
  }
}

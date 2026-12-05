import 'dart:math';

import '../../../core/utils/data_hora.dart';
import '../../quadras/domain/quadra.dart';
import '../domain/agendamento_erro.dart';
import '../domain/convite.dart';
import '../domain/reserva.dart';

/// Reserva do seed (docs/db/seed_v1.md). [dias] conta a partir da segunda-feira
/// da semana atual, como no seed do banco.
typedef _ReservaSeed = ({
  int dias,
  String quadraId,
  int hora,
  String nome,
  String telefone,
});

/// Dados e regras de exemplo das telas do cliente (T62) e do painel do
/// proprietário (T20, T21, T22, T23).
///
/// Imita o banco (docs/db/schema_bate_bola.md e seed_v1.md): quadras do seed,
/// janelas de funcionamento, as mesmas reservas do seed, limite de 2 horários
/// por dia por telefone, horizonte de 30 dias e os códigos de erro das regras.
///
/// TODO(back-end): trocar por dados reais quando a camada de acesso aos dados
/// (T58) estiver pronta. `buscarHorariosLivres` equivale a
/// `horarios_disponiveis` (T57) e `agendar` a `agendar_horario`. As telas só
/// usam os métodos desta classe.
class DadosSimulados {
  DadosSimulados._();

  /// Quadras cadastradas, ativas ou não. Os testes trocam a lista (por
  /// exemplo, para não haver nenhuma quadra ativa).
  static List<Quadra> quadras = List.of(_quadrasIniciais);

  static const _quadrasIniciais = [
    // Segunda a sexta, das 8h às 18h; sábado, das 8h às 12h.
    Quadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: 'Saibro, coberta',
      cidade: 'Ouro Preto',
      uf: 'MG',
      janelas: [
        JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 2, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 3, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 4, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 5, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 6, horaInicio: 8, horaFim: 12),
      ],
    ),
    // Segunda a sexta, das 8h às 18h.
    Quadra(
      id: '3',
      nome: 'Quadra 3',
      descricao: 'Rápida, descoberta',
      cidade: 'João Monlevade',
      uf: 'MG',
      janelas: [
        JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 2, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 3, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 4, horaInicio: 8, horaFim: 18),
        JanelaFuncionamento(diaSemana: 5, horaInicio: 8, horaFim: 18),
      ],
    ),
    // Desativada: serve para mostrar que ela não aparece para o cliente.
    Quadra(
      id: '4',
      nome: 'Quadra 4',
      descricao: 'Em manutenção',
      ativa: false,
      cidade: 'Ouro Preto',
      uf: 'MG',
    ),
  ];

  /// Até quantos dias à frente é possível agendar.
  static const horizonteDias = 30;

  /// Máximo de horários por dia para o mesmo telefone.
  static const limitePorDia = 2;

  static const _seed = <_ReservaSeed>[
    (
      dias: 7,
      quadraId: '1',
      hora: 9,
      nome: 'Maria Souza Lima',
      telefone: '31999990001',
    ),
    (
      dias: 7,
      quadraId: '1',
      hora: 10,
      nome: 'João Pereira Alves',
      telefone: '31999990002',
    ),
    (
      dias: 8,
      quadraId: '1',
      hora: 10,
      nome: 'Carlos Eduardo Dias',
      telefone: '31999990000',
    ),
    (
      dias: 8,
      quadraId: '1',
      hora: 11,
      nome: 'Carlos Eduardo Dias',
      telefone: '31999990000',
    ),
    (
      dias: 9,
      quadraId: '3',
      hora: 14,
      nome: 'Ana Clara Rocha',
      telefone: '31999990003',
    ),
    (
      dias: 12,
      quadraId: '1',
      hora: 9,
      nome: 'Beatriz Nogueira Costa',
      telefone: '31999990004',
    ),
    (
      dias: 21,
      quadraId: '3',
      hora: 15,
      nome: 'Eduardo Martins Prado',
      telefone: '31999990005',
    ),
  ];

  /// Relógio usado pelas regras, no horário de Brasília (P10). Os testes
  /// trocam por uma data fixa.
  static DateTime Function() agora = agoraEmBrasilia;

  /// Tempo de espera que imita a chamada ao banco. Os testes usam zero.
  static Duration atraso = const Duration(milliseconds: 400);

  /// Faz `buscarHorariosLivres` falhar, para testar a tela de erro.
  static bool simularFalha = false;

  static final List<Reserva> _reservas = [];
  static final List<Reserva> _reservasArquivadas = [];
  static final Map<String, Set<DateTime>> _datasBloqueadas = {};
  static int _contador = 0;

  /// Próximo id de quadra cadastrada no painel (as do seed vão até 4).
  static int _contadorQuadras = 4;

  /// Volta ao estado inicial (só para testes).
  static void reiniciar() {
    _reservas.clear();
    _reservasArquivadas.clear();
    _datasBloqueadas.clear();
    _convidados.clear();
    quadras = List.of(_quadrasIniciais);
    _contador = 0;
    _contadorQuadras = 4;
    agora = agoraEmBrasilia;
    atraso = const Duration(milliseconds: 400);
    simularFalha = false;
  }

  /// Data de hoje, sem a hora.
  static DateTime hoje() => _soData(agora());

  /// Todas as quadras, ativas ou não (para o painel do proprietário).
  static List<Quadra> todasQuadras() => List.unmodifiable(quadras);

  /// Só as quadras ativas aparecem para o cliente.
  static List<Quadra> quadrasAtivas({DateTime? data}) => [
    for (final quadra in quadras)
      if (quadra.ativa && (data == null || !dataBloqueada(quadra.id, data)))
        quadra,
  ];

  /// Versão assíncrona de [quadrasAtivas], como será a leitura no banco: demora
  /// um pouco e pode falhar.
  static Future<List<Quadra>> buscarQuadrasAtivas({DateTime? data}) async {
    if (atraso != Duration.zero) {
      await Future<void>.delayed(atraso);
    }
    if (simularFalha) {
      throw Exception('Falha simulada ao buscar as quadras.');
    }
    return quadrasAtivas(data: data);
  }

  static Quadra? quadraPorId(String id) {
    for (final quadra in quadras) {
      if (quadra.id == id) return quadra;
    }
    return null;
  }

  /// Indica se já existe outra quadra com esse nome, sem diferenciar
  /// maiúsculas nem espaços nas pontas. No banco o nome é único.
  /// [ignorarId] é a quadra que está sendo editada.
  static bool nomeEmUso(String nome, {String? ignorarId}) {
    final procurado = nome.trim().toLowerCase();
    return quadras.any(
      (quadra) =>
          quadra.id != ignorarId &&
          quadra.nome.trim().toLowerCase() == procurado,
    );
  }

  /// Cadastra uma quadra nova (T21). Começa ativa.
  static Quadra cadastrarQuadra({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    String? fotoUrl,
    String rua = '',
    String numero = '',
    String complemento = '',
    String bairro = '',
    String cidade = '',
    String uf = '',
    String cep = '',
  }) {
    final quadra = Quadra(
      id: '${++_contadorQuadras}',
      nome: nome,
      descricao: descricao,
      janelas: janelas,
      fotoUrl: fotoUrl,
      rua: rua.trim(),
      numero: numero.trim(),
      complemento: complemento.trim(),
      bairro: bairro.trim(),
      cidade: cidade,
      uf: uf,
      cep: cep.replaceAll(RegExp(r'\D'), ''),
    );
    quadras.add(quadra);
    return quadra;
  }

  /// Edita nome, descrição, horários e foto de uma quadra existente (T21,
  /// T23). Sem [fotoUrl], mantém a foto atual; com [removerFoto], tira a foto.
  static Quadra editarQuadra({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    String? fotoUrl,
    bool removerFoto = false,
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
  }) {
    final indice = quadras.indexWhere((quadra) => quadra.id == id);
    final editada = quadras[indice].copiar(
      nome: nome,
      descricao: descricao,
      janelas: janelas,
      fotoUrl: fotoUrl,
      removerFoto: removerFoto,
      rua: rua?.trim(),
      numero: numero?.trim(),
      complemento: complemento?.trim(),
      bairro: bairro?.trim(),
      cidade: cidade,
      uf: uf,
      cep: cep?.replaceAll(RegExp(r'\D'), ''),
    );
    quadras[indice] = editada;
    return editada;
  }

  /// Ativa ou desativa uma quadra (T22). Quadras desativadas somem da lista
  /// do cliente; as reservas já feitas não são alteradas.
  static Quadra alterarSituacao({required String id, required bool ativa}) {
    final indice = quadras.indexWhere((quadra) => quadra.id == id);
    final alterada = quadras[indice].copiar(ativa: ativa);
    quadras[indice] = alterada;
    return alterada;
  }

  /// Remove uma quadra da lista simulada, preservando as reservas existentes.
  static void removerQuadra(String id) {
    _reservasArquivadas.addAll(
      _reservasDoSeed().where((reserva) => reserva.horario.quadra.id == id),
    );
    quadras.removeWhere((quadra) => quadra.id == id);
  }

  /// Conta reservas da quadra a partir de hoje, inclusive, no horário local.
  static int contarReservasFuturas(String id) {
    final hojeData = hoje();
    return _todasAsReservas()
        .where(
          (reserva) =>
              reserva.horario.quadra.id == id &&
              !reserva.horario.data.isBefore(hojeData),
        )
        .length;
  }

  /// Datas em que a quadra está fechada para novas reservas.
  static List<DateTime> datasBloqueadas(String id) =>
      [...(_datasBloqueadas[id] ?? const <DateTime>{})]..sort();

  /// Bloqueia o dia inteiro sem cancelar reservas já feitas.
  static void bloquearData({required String id, required DateTime data}) {
    _datasBloqueadas.putIfAbsent(id, () => <DateTime>{}).add(_soData(data));
  }

  /// Reabre a quadra para novas reservas nessa data.
  static void desbloquearData({required String id, required DateTime data}) {
    _datasBloqueadas[id]?.remove(_soData(data));
  }

  static bool dataBloqueada(String id, DateTime data) =>
      _datasBloqueadas[id]?.contains(_soData(data)) ?? false;

  /// Horas livres (início de cada horário de 1 hora) da quadra na data.
  static List<int> horariosLivres(Quadra quadra, DateTime data) {
    if (!quadra.ativa || dataBloqueada(quadra.id, data)) return const [];
    final dia = _soData(data);
    return [
      for (final hora in _horasDeFuncionamento(quadra, dia))
        if (!_jaPassou(dia, hora) && !_ocupado(quadra, dia, hora)) hora,
    ];
  }

  /// Versão assíncrona de [horariosLivres], como será a chamada ao banco: demora
  /// um pouco e pode falhar.
  static Future<List<int>> buscarHorariosLivres(
    Quadra quadra,
    DateTime data,
  ) async {
    if (atraso != Duration.zero) {
      await Future<void>.delayed(atraso);
    }
    if (simularFalha) {
      throw Exception('Falha simulada ao buscar os horários.');
    }
    return horariosLivres(quadra, data);
  }

  /// Primeiro dia, a partir de [desde], em que a quadra tem horário livre.
  static DateTime primeiroDiaComHorarios(Quadra quadra, DateTime desde) {
    var dia = _soData(desde);
    for (var i = 0; i <= horizonteDias; i++) {
      if (horariosLivres(quadra, dia).isNotEmpty) return dia;
      dia = DateTime(dia.year, dia.month, dia.day + 1);
    }
    return _soData(desde);
  }

  /// Cria o agendamento ou lança [AgendamentoException] com o código da regra
  /// violada, na mesma ordem em que o banco verifica.
  static Future<Reserva> agendar({
    required HorarioEscolhido horario,
    required String nome,
    required String telefone,
  }) async {
    if (atraso != Duration.zero) {
      await Future<void>.delayed(atraso);
    }

    final nomeLimpo = nome.trim();
    if (nomeLimpo.length < 5 || !nomeLimpo.contains(' ')) {
      throw const AgendamentoException(
        CodigoErroAgendamento.dadosObrigatorios,
        'Informe o nome completo e o telefone.',
      );
    }

    // O banco guarda só os dígitos e remove o código do país (55).
    var digitos = telefone.replaceAll(RegExp(r'\D'), '');
    if ((digitos.length == 12 || digitos.length == 13) &&
        digitos.startsWith('55')) {
      digitos = digitos.substring(2);
    }
    if (digitos.length != 10 && digitos.length != 11) {
      throw const AgendamentoException(
        CodigoErroAgendamento.dadosObrigatorios,
        'Informe um telefone válido, com DDD.',
      );
    }

    final quadra = horario.quadra;
    final dia = _soData(horario.data);
    final hora = horario.hora;

    if (!quadra.ativa) {
      throw const AgendamentoException(
        CodigoErroAgendamento.quadraIndisponivel,
        'Esta quadra não está disponível para agendamento.',
      );
    }
    if (dataBloqueada(quadra.id, dia)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.quadraBloqueadaData,
        'Esta quadra está bloqueada para novas reservas nesta data.',
      );
    }
    if (!_horasDeFuncionamento(quadra, dia).contains(hora)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.foraDaDisponibilidade,
        'Este horário está fora do período de funcionamento da quadra.',
      );
    }
    if (_jaPassou(dia, hora)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.horarioPassado,
        'Não é possível agendar um horário que já passou.',
      );
    }
    if (dia.isAfter(hoje().add(const Duration(days: horizonteDias)))) {
      throw const AgendamentoException(
        CodigoErroAgendamento.horizonteExcedido,
        'Só é possível agendar com até 30 dias de antecedência.',
      );
    }

    final doTelefoneNoDia = _todasAsReservas()
        .where((r) => r.telefone == digitos && _mesmaData(r.horario.data, dia))
        .length;
    if (doTelefoneNoDia >= limitePorDia) {
      throw const AgendamentoException(
        CodigoErroAgendamento.limiteDiario,
        'O limite é de 2 horários por dia para o mesmo telefone.',
      );
    }
    if (_ocupado(quadra, dia, hora)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.horarioOcupado,
        'Este horário não está mais disponível.',
      );
    }

    final reserva = Reserva(
      id: '${++_contador}',
      horario: HorarioEscolhido(quadra: quadra, data: dia, hora: hora),
      nomeCliente: nomeLimpo,
      telefone: digitos,
      codigo: gerarCodigoReserva(),
    );
    _reservas.add(reserva);
    return reserva;
  }

  /// Convidados de cada reserva (id da reserva → nome e telefone).
  static final Map<String, List<({String nome, String telefone})>> _convidados =
      {};

  static Reserva? _reservaDoCodigo(String codigo) {
    final procurado = normalizarCodigoReserva(codigo);
    if (procurado.isEmpty) return null;
    for (final reserva in _todasAsReservas()) {
      if (reserva.codigo == procurado) return reserva;
    }
    return null;
  }

  /// O convite da reserva com o [codigo], ou `null`.
  static Convite? verConvite(String codigo) {
    final reserva = _reservaDoCodigo(codigo);
    if (reserva == null) return null;
    final lista = _convidados[reserva.id] ?? const [];
    return Convite(
      codigo: reserva.codigo,
      quadraNome: reserva.horario.quadra.nome,
      nomeEspaco: reserva.horario.quadra.nomeEspaco,
      data: reserva.horario.data,
      hora: reserva.horario.hora,
      responsavel: primeiroNome(reserva.nomeCliente),
      convidados: [for (final c in lista) primeiroNome(c.nome)],
      vagas: maxConvidados - lista.length,
      encerrado: jogoComecou(reserva, agora()),
    );
  }

  /// Confirma presença no convite, com as mesmas regras de
  /// `entrar_no_convite` no banco.
  static Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) async {
    await Future<void>.delayed(atraso);
    final nomeLimpo = nome.trim();
    var digitos = telefone.replaceAll(RegExp(r'\D'), '');
    if ((digitos.length == 12 || digitos.length == 13) &&
        digitos.startsWith('55')) {
      digitos = digitos.substring(2);
    }
    if (nomeLimpo.length < 2 ||
        nomeLimpo.length > 120 ||
        !RegExp(r'^\d{10,11}$').hasMatch(digitos)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.dadosObrigatorios,
        'Informe seu nome e um telefone válido, com DDD.',
      );
    }
    final reserva = _reservaDoCodigo(codigo);
    if (reserva == null) {
      throw const AgendamentoException(
        CodigoErroAgendamento.conviteInvalido,
        'Convite não encontrado. Confira o link.',
      );
    }
    if (jogoComecou(reserva, agora())) {
      throw const AgendamentoException(
        CodigoErroAgendamento.conviteEncerrado,
        'Este jogo já começou ou já passou.',
      );
    }
    final lista = _convidados.putIfAbsent(reserva.id, () => []);
    if (reserva.telefone == digitos ||
        lista.any((c) => c.telefone == digitos)) {
      throw const AgendamentoException(
        CodigoErroAgendamento.jaConfirmado,
        'Este telefone já está confirmado neste jogo.',
      );
    }
    if (lista.length >= maxConvidados) {
      throw const AgendamentoException(
        CodigoErroAgendamento.conviteLotado,
        'O jogo já está completo.',
      );
    }
    lista.add((nome: nomeLimpo, telefone: digitos));
  }

  /// Nome completo dos convidados de cada reserva do telefone, de hoje em
  /// diante (Minhas reservas).
  static Map<String, List<String>> convidadosDoTelefone(String telefone) => {
    for (final reserva in consultarReservas(telefone: telefone))
      if (_convidados[reserva.id] case final lista? when lista.isNotEmpty)
        reserva.id: [for (final c in lista) c.nome],
  };

  /// Jogos de hoje em diante em que o telefone confirmou presença como
  /// convidado. O nome em cada reserva é o primeiro nome de quem reservou.
  static List<Reserva> reservasComoConvidado(String telefone) {
    var digitos = telefone.replaceAll(RegExp(r'\D'), '');
    if ((digitos.length == 12 || digitos.length == 13) &&
        digitos.startsWith('55')) {
      digitos = digitos.substring(2);
    }
    final hojeData = hoje();
    return [
      for (final reserva in _todasAsReservas())
        if (!reserva.horario.data.isBefore(hojeData) &&
            (_convidados[reserva.id] ?? const []).any(
              (c) => c.telefone == digitos,
            ))
          Reserva(
            id: reserva.id,
            codigo: reserva.codigo,
            horario: reserva.horario,
            nomeCliente: primeiroNome(reserva.nomeCliente),
            telefone: digitos,
          ),
    ]..sort((a, b) {
      final porData = a.horario.data.compareTo(b.horario.data);
      return porData != 0 ? porData : a.horario.hora.compareTo(b.horario.hora);
    });
  }

  /// Reservas do telefone de hoje em diante, em ordem (Minhas reservas).
  static List<Reserva> consultarReservas({required String telefone}) {
    final digitos = telefone.replaceAll(RegExp(r'\D'), '');
    final numero =
        (digitos.length == 12 || digitos.length == 13) &&
            digitos.startsWith('55')
        ? digitos.substring(2)
        : digitos;
    final hojeData = hoje();
    return [
      for (final reserva in _todasAsReservas())
        if (reserva.telefone == numero &&
            !reserva.horario.data.isBefore(hojeData))
          reserva,
    ]..sort((a, b) {
      final porData = a.horario.data.compareTo(b.horario.data);
      return porData != 0 ? porData : a.horario.hora.compareTo(b.horario.hora);
    });
  }

  static DateTime _soData(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  static bool _mesmaData(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Reservas do seed, com as datas calculadas a partir da segunda-feira da
  /// semana atual. Ignora as de quadras que não existem mais na lista.
  static List<Reserva> _reservasDoSeed() {
    final hojeData = hoje();
    final segunda = DateTime(
      hojeData.year,
      hojeData.month,
      hojeData.day - (hojeData.weekday - 1),
    );
    return [
      for (final item in _seed)
        if (quadraPorId(item.quadraId) case final quadra?)
          Reserva(
            id: 'seed-${item.dias}-${item.quadraId}-${item.hora}',
            horario: HorarioEscolhido(
              quadra: quadra,
              data: DateTime(
                segunda.year,
                segunda.month,
                segunda.day + item.dias,
              ),
              hora: item.hora,
            ),
            nomeCliente: item.nome,
            telefone: item.telefone,
            codigo: codigoDoSeed(item.dias, item.quadraId, item.hora),
          ),
    ];
  }

  /// Código fixo de cada reserva do seed, para os testes e a demonstração.
  static String codigoDoSeed(int dias, String quadraId, int hora) =>
      gerarCodigoReserva(Random(dias * 1000 + int.parse(quadraId) * 24 + hora));

  static List<Reserva> _todasAsReservas() => [
    ..._reservasDoSeed(),
    ..._reservasArquivadas,
    ..._reservas,
  ];

  /// Todas as reservas (seed + feitas na sessão), para as telas do
  /// proprietário (T31, T32).
  static List<Reserva> todasAsReservas() => _todasAsReservas();

  /// Horas de funcionamento da quadra no dia, pelas janelas cadastradas (T23).
  static List<int> _horasDeFuncionamento(Quadra quadra, DateTime dia) => [
    for (final janela in quadra.janelas)
      if (janela.diaSemana == dia.weekday % 7)
        for (var hora = janela.horaInicio; hora < janela.horaFim; hora++) hora,
  ];

  static bool _jaPassou(DateTime dia, int hora) {
    final hojeData = hoje();
    if (dia.isBefore(hojeData)) return true;
    return _mesmaData(dia, hojeData) && hora <= agora().hour;
  }

  static bool _ocupado(Quadra quadra, DateTime dia, int hora) {
    return _todasAsReservas().any(
      (r) =>
          r.horario.quadra.id == quadra.id &&
          _mesmaData(r.horario.data, dia) &&
          r.horario.hora == hora,
    );
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/data_hora.dart';
import '../../quadras/domain/quadra.dart';
import '../domain/agendamento_erro.dart';
import '../domain/convite.dart';
import '../domain/reserva.dart';
import 'agendamento_repositorio.dart';

/// Repositório ligado ao Supabase (T58, T29).
///
/// O cliente não tem login: a leitura das quadras usa a policy pública (só
/// ativas e não removidas) e os horários e a reserva usam as funções
/// `horarios_disponiveis` e `agendar_horario`, que aplicam as regras no banco.
class AgendamentoSupabase implements AgendamentoRepositorio {
  AgendamentoSupabase([SupabaseClient? cliente]) : _cliente = cliente;

  final SupabaseClient? _cliente;

  SupabaseClient get _db => _cliente ?? Supabase.instance.client;

  /// Quantos dias à frente procurar o primeiro dia com horário livre. Cada dia
  /// é uma chamada ao banco, então a busca para antes do horizonte de 30 dias.
  static const _diasParaProcurar = 7;

  /// Colunas lidas pelo cliente, com o nome do espaço do proprietário e,
  /// se o banco já tiver a coluna, a foto ([comColunasOpcionais]).
  static String _colunasPublicas(String foto) =>
      'id, nome, descricao, ativa$foto, proprietarios(nome_espaco)';

  @override
  DateTime hoje() => hojeEmBrasilia();

  @override
  Future<List<Quadra>> buscarQuadrasAtivas({DateTime? data}) async {
    final linhas = await comColunasOpcionais(
      (foto) => _db
          .from('quadras')
          .select(_colunasPublicas(foto))
          // Filtra aqui também: logado como proprietário, o RLS devolve
          // também as quadras desativadas dele.
          .eq('ativa', true)
          .isFilter('excluida_em', null)
          .order('nome', ascending: true),
    );
    if (data == null) {
      return [for (final linha in linhas) quadraDaLinha(linha)];
    }

    final linhasBloqueadas = await _db.rpc<List<dynamic>>(
      'quadras_bloqueadas_na_data',
      params: {'p_data': dataDoBanco(data)},
    );
    final idsBloqueados = {
      for (final linha in linhasBloqueadas)
        (linha as Map<String, dynamic>)['quadra_id'] as String,
    };
    return [
      for (final linha in linhas)
        if (!idsBloqueados.contains(linha['id'] as String))
          quadraDaLinha(linha),
    ];
  }

  @override
  Future<Quadra?> buscarQuadra(String id) async {
    final linha = await comColunasOpcionais(
      (foto) => _db
          .from('quadras')
          .select(_colunasPublicas(foto))
          .eq('id', id)
          .eq('ativa', true)
          .isFilter('excluida_em', null)
          .maybeSingle(),
    );
    return linha == null ? null : quadraDaLinha(linha);
  }

  @override
  Future<List<int>> buscarHorariosLivres(Quadra quadra, DateTime data) async {
    final linhas = await _db.rpc<List<dynamic>>(
      'horarios_disponiveis',
      params: {'p_quadra_id': quadra.id, 'p_data': dataDoBanco(data)},
    );
    return [
      for (final linha in linhas)
        ((linha as Map<String, dynamic>)['hora_inicio'] as num).toInt(),
    ];
  }

  @override
  Future<DateTime> primeiroDiaComHorarios(Quadra quadra, DateTime desde) async {
    var dia = DateTime(desde.year, desde.month, desde.day);
    for (var i = 0; i < _diasParaProcurar; i++) {
      if ((await buscarHorariosLivres(quadra, dia)).isNotEmpty) return dia;
      dia = DateTime(dia.year, dia.month, dia.day + 1);
    }
    return DateTime(desde.year, desde.month, desde.day);
  }

  @override
  Future<Reserva> agendar({
    required HorarioEscolhido horario,
    required String nome,
    required String telefone,
  }) async {
    final List<dynamic> linhas;
    try {
      linhas = await _db.rpc<List<dynamic>>(
        'agendar_horario',
        params: {
          'p_quadra_id': horario.quadra.id,
          'p_data': dataDoBanco(horario.data),
          'p_hora_inicio': horario.hora,
          'p_nome': nome.trim(),
          'p_telefone': telefone,
        },
      );
    } on PostgrestException catch (erro) {
      throw erroDoBanco(erro);
    }

    final linha = linhas.single as Map<String, dynamic>;
    return Reserva(
      id: linha['agendamento_id'] as String,
      horario: horario,
      nomeCliente: nome.trim(),
      telefone: somenteDigitos(telefone),
      codigo: (linha['codigo'] as String?) ?? '',
    );
  }

  @override
  Future<List<Reserva>> consultarReservas({required String telefone}) async {
    final linhas = await _db.rpc<List<dynamic>>(
      'consultar_reservas',
      params: {'p_telefone': somenteDigitos(telefone)},
    );
    return [
      for (final item in linhas)
        reservaDaConsulta(item as Map<String, dynamic>, telefone),
    ];
  }

  @override
  Future<Convite?> verConvite(String codigo) async {
    final linhas = await _db.rpc<List<dynamic>>(
      'ver_convite',
      params: {'p_codigo': normalizarCodigoReserva(codigo)},
    );
    if (linhas.isEmpty) return null;
    return conviteDaLinha(linhas.first as Map<String, dynamic>);
  }

  @override
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) async {
    try {
      await _db.rpc<void>(
        'entrar_no_convite',
        params: {
          'p_codigo': normalizarCodigoReserva(codigo),
          'p_nome': nome.trim(),
          'p_telefone': somenteDigitos(telefone),
        },
      );
    } on PostgrestException catch (erro) {
      throw erroDoBanco(erro);
    }
  }

  @override
  Future<Map<String, List<String>>> convidadosDoTelefone(
    String telefone,
  ) async {
    final linhas = await _db.rpc<List<dynamic>>(
      'convidados_do_telefone',
      params: {'p_telefone': somenteDigitos(telefone)},
    );
    final porReserva = <String, List<String>>{};
    for (final item in linhas) {
      final linha = item as Map<String, dynamic>;
      porReserva
          .putIfAbsent(linha['agendamento_id'] as String, () => [])
          .add(linha['nome'] as String);
    }
    return porReserva;
  }

  @override
  Future<List<Reserva>> reservasComoConvidado(String telefone) async {
    final linhas = await _db.rpc<List<dynamic>>(
      'reservas_como_convidado',
      params: {'p_telefone': somenteDigitos(telefone)},
    );
    return [
      for (final item in linhas)
        reservaComoConvidado(item as Map<String, dynamic>, telefone),
    ];
  }
}

/// Converte uma linha de `reservas_como_convidado`: o nome é o de quem
/// reservou (só o primeiro) e o telefone é o do convidado.
Reserva reservaComoConvidado(Map<String, dynamic> linha, String telefone) =>
    reservaDaConsulta({
      ...linha,
      'nome_cliente': linha['responsavel'],
    }, telefone);

/// Converte uma linha de `ver_convite`.
Convite conviteDaLinha(Map<String, dynamic> linha) {
  final data = DateTime.parse(linha['data'] as String);
  return Convite(
    codigo: linha['codigo'] as String,
    quadraNome: linha['quadra_nome'] as String,
    nomeEspaco: ((linha['nome_espaco'] as String?) ?? '').trim(),
    data: DateTime(data.year, data.month, data.day),
    hora: (linha['hora_inicio'] as num).toInt(),
    responsavel: linha['responsavel'] as String,
    convidados: [
      for (final nome in (linha['convidados'] as List<dynamic>? ?? []))
        nome as String,
    ],
    vagas: (linha['vagas'] as num).toInt(),
    encerrado: linha['encerrado'] as bool,
  );
}

/// Converte uma linha de `consultar_reservas` (Minhas reservas).
Reserva reservaDaConsulta(Map<String, dynamic> linha, String telefone) {
  final data = DateTime.parse(linha['data'] as String);
  return Reserva(
    id: linha['agendamento_id'] as String,
    codigo: (linha['codigo'] as String?) ?? '',
    horario: HorarioEscolhido(
      quadra: Quadra(
        id: linha['quadra_id'] as String,
        nome: linha['quadra_nome'] as String,
        descricao: '',
        nomeEspaco: ((linha['nome_espaco'] as String?) ?? '').trim(),
      ),
      data: DateTime(data.year, data.month, data.day),
      hora: (linha['hora_inicio'] as num).toInt(),
    ),
    nomeCliente: linha['nome_cliente'] as String,
    telefone: somenteDigitos(telefone),
  );
}

/// Converte uma linha da tabela `quadras`. As janelas de funcionamento não vêm
/// junto: o público não lê `disponibilidades`, e os horários livres já saem
/// prontos da função `horarios_disponiveis`.
Quadra quadraDaLinha(Map<String, dynamic> linha) => Quadra(
  id: linha['id'] as String,
  nome: linha['nome'] as String,
  descricao: (linha['descricao'] as String?) ?? '',
  ativa: (linha['ativa'] as bool?) ?? true,
  nomeEspaco: _nomeEspaco(linha['proprietarios']),
  fotoUrl: linha['foto_url'] as String?,
  rua: ((linha['rua'] as String?) ?? '').trim(),
  numero: ((linha['numero'] as String?) ?? '').trim(),
  complemento: ((linha['complemento'] as String?) ?? '').trim(),
  bairro: ((linha['bairro'] as String?) ?? '').trim(),
  cidade: ((linha['cidade'] as String?) ?? '').trim(),
  uf: ((linha['uf'] as String?) ?? '').trim(),
  cep: ((linha['cep'] as String?) ?? '').trim(),
);

String _nomeEspaco(Object? proprietario) => proprietario is Map
    ? ((proprietario['nome_espaco'] as String?) ?? '').trim()
    : '';

/// Colunas opcionais da quadra, da mais nova para a mais antiga: endereço
/// (`20261206050000_enderecos_quadras.sql`) e foto
/// (`20261205210000_quadras_foto.sql`).
const colunasOpcionaisQuadra = [
  ', foto_url, rua, numero, complemento, bairro, cidade, uf, cep',
  ', foto_url, cidade, uf',
  ', foto_url',
  '',
];

/// Faz a consulta pedindo também as colunas opcionais da quadra; se o banco
/// ainda não tiver alguma delas (migration não aplicada), repete pedindo
/// menos. Sem as colunas, a quadra fica com a foto padrão e sem cidade.
Future<T> comColunasOpcionais<T>(
  Future<T> Function(String extras) consulta,
) async {
  for (final extras in colunasOpcionaisQuadra) {
    try {
      return await consulta(extras);
    } on PostgrestException catch (erro) {
      // 42703 = coluna inexistente.
      if (erro.code != '42703' || extras.isEmpty) rethrow;
    }
  }
  throw StateError('colunasOpcionaisQuadra termina com a consulta sem extras');
}

/// Data no formato do Postgres (`2026-12-05`).
String dataDoBanco(DateTime data) =>
    '${data.year.toString().padLeft(4, '0')}-'
    '${data.month.toString().padLeft(2, '0')}-'
    '${data.day.toString().padLeft(2, '0')}';

/// Só os dígitos, sem o código do país, como o banco guarda o telefone.
String somenteDigitos(String telefone) {
  final digitos = telefone.replaceAll(RegExp(r'\D'), '');
  if ((digitos.length == 12 || digitos.length == 13) &&
      digitos.startsWith('55')) {
    return digitos.substring(2);
  }
  return digitos;
}

/// Traduz o erro do banco para a regra violada. O código vem em `details`
/// (docs/db/schema_bate_bola.md, seção 3).
Exception erroDoBanco(PostgrestException erro) {
  final codigo = CodigoErroAgendamento.doBanco(erro.details?.toString());
  if (codigo == null) return erro;
  return AgendamentoException(codigo, erro.message);
}

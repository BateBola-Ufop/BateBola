import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/utils/data_hora.dart';
import '../../agendamento/data/agendamento_supabase.dart';
import '../../agendamento/data/dados_simulados.dart';
import '../domain/quadra.dart';

/// Nome de quadra que já existe (no banco o nome é único).
class NomeQuadraEmUsoException implements Exception {
  const NomeQuadraEmUsoException();

  String get mensagem => 'Já existe uma quadra com esse nome';
}

/// Cadastro de quadras pelo proprietário logado (T20 a T23).
abstract class QuadrasRepositorio {
  /// O Supabase quando as chaves foram informadas no build, senão os dados
  /// simulados. Os testes podem trocar.
  static QuadrasRepositorio atual = supabaseConfigurado
      ? QuadrasSupabase()
      : const QuadrasSimuladas();

  /// Todas as quadras não removidas, ativas ou não, com as janelas.
  Future<List<Quadra>> todas();

  /// A quadra com as janelas, ou `null` se não existir.
  Future<Quadra?> buscar(String id);

  /// Cadastra uma quadra ativa. Lança [NomeQuadraEmUsoException].
  Future<void> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  });

  /// Troca nome, descrição e janelas. Lança [NomeQuadraEmUsoException].
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  });

  /// Remove a quadra (exclusão lógica): ela some da lista do cliente e do
  /// painel, mas o histórico de agendamentos e o relatório continuam intactos.
  Future<void> remover({required String id});

  /// Quantidade de agendamentos de hoje em diante nesta quadra.
  Future<int> contarReservasFuturas({required String id});

  /// Ativa ou desativa (T22). Desativada, some da lista do cliente.
  Future<void> alterarSituacao({required String id, required bool ativa});
}

class QuadrasSimuladas implements QuadrasRepositorio {
  const QuadrasSimuladas();

  @override
  Future<List<Quadra>> todas() async => DadosSimulados.todasQuadras();

  @override
  Future<Quadra?> buscar(String id) async => DadosSimulados.quadraPorId(id);

  @override
  Future<void> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) async {
    if (DadosSimulados.nomeEmUso(nome)) throw const NomeQuadraEmUsoException();
    DadosSimulados.cadastrarQuadra(
      nome: nome,
      descricao: descricao,
      janelas: janelas,
    );
  }

  @override
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) async {
    if (DadosSimulados.nomeEmUso(nome, ignorarId: id)) {
      throw const NomeQuadraEmUsoException();
    }
    DadosSimulados.editarQuadra(
      id: id,
      nome: nome,
      descricao: descricao,
      janelas: janelas,
    );
  }

  @override
  Future<void> remover({required String id}) async {
    DadosSimulados.removerQuadra(id);
  }

  @override
  Future<int> contarReservasFuturas({required String id}) async =>
      DadosSimulados.contarReservasFuturas(id);

  @override
  Future<void> alterarSituacao({
    required String id,
    required bool ativa,
  }) async {
    DadosSimulados.alterarSituacao(id: id, ativa: ativa);
  }
}

/// Grava em `quadras` e `disponibilidades` com as policies do proprietário.
class QuadrasSupabase implements QuadrasRepositorio {
  QuadrasSupabase([SupabaseClient? cliente]) : _cliente = cliente;

  final SupabaseClient? _cliente;

  SupabaseClient get _db => _cliente ?? Supabase.instance.client;

  static const _colunas =
      'id, nome, descricao, ativa, '
      'disponibilidades(dia_semana, hora_inicio, hora_fim)';

  /// Id do proprietário logado. O RLS também deixa o proprietário ler as
  /// quadras ativas dos outros espaços (a leitura pública), então o painel
  /// filtra pelo dono (T68).
  String get _dono => _db.auth.currentUser?.id ?? '';

  @override
  Future<List<Quadra>> todas() async {
    final linhas = await _db
        .from('quadras')
        .select(_colunas)
        .eq('proprietario_id', _dono)
        .isFilter('excluida_em', null)
        .order('nome', ascending: true);
    return [for (final linha in linhas) quadraComJanelas(linha)];
  }

  @override
  Future<Quadra?> buscar(String id) async {
    final linha = await _db
        .from('quadras')
        .select(_colunas)
        .eq('id', id)
        .eq('proprietario_id', _dono)
        .isFilter('excluida_em', null)
        .maybeSingle();
    return linha == null ? null : quadraComJanelas(linha);
  }

  @override
  Future<void> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) async {
    final Map<String, dynamic> linha;
    try {
      linha = await _db
          .from('quadras')
          .insert({'nome': nome, 'descricao': descricao})
          .select('id')
          .single();
    } on PostgrestException catch (erro) {
      throw _traduzir(erro);
    }
    await _gravarJanelas(linha['id'] as String, janelas);
  }

  @override
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
  }) async {
    try {
      await _db
          .from('quadras')
          .update({'nome': nome, 'descricao': descricao})
          .eq('id', id);
    } on PostgrestException catch (erro) {
      throw _traduzir(erro);
    }
    // As janelas são trocadas inteiras: apaga as antigas e grava as novas.
    await _db.from('disponibilidades').delete().eq('quadra_id', id);
    await _gravarJanelas(id, janelas);
  }

  @override
  Future<void> remover({required String id}) async {
    // A exclusão lógica preserva o histórico e evita a restrição da chave estrangeira.
    final alteradas = await _db
        .from('quadras')
        .update({'excluida_em': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id)
        .eq('proprietario_id', _dono)
        .isFilter('excluida_em', null)
        .select('id');

    if (alteradas.isEmpty) {
      throw StateError('A quadra não existe ou não pôde ser removida.');
    }
  }

  @override
  Future<int> contarReservasFuturas({required String id}) async => _db
      .from('agendamentos')
      .count()
      .eq('quadra_id', id)
      .gte('data', dataDoBanco(hojeEmBrasilia()));

  @override
  Future<void> alterarSituacao({required String id, required bool ativa}) =>
      _db.from('quadras').update({'ativa': ativa}).eq('id', id);

  Future<void> _gravarJanelas(
    String quadraId,
    List<JanelaFuncionamento> janelas,
  ) async {
    if (janelas.isEmpty) return;
    await _db.from('disponibilidades').insert([
      for (final janela in janelas)
        {
          'quadra_id': quadraId,
          'dia_semana': janela.diaSemana,
          'hora_inicio': janela.horaInicio,
          'hora_fim': janela.horaFim,
        },
    ]);
  }

  /// 23505 = violação de índice único (o nome da quadra, por proprietário).
  Exception _traduzir(PostgrestException erro) =>
      erro.code == '23505' ? const NomeQuadraEmUsoException() : erro;
}

/// Converte uma linha de `quadras` com as `disponibilidades` embutidas.
Quadra quadraComJanelas(Map<String, dynamic> linha) {
  final base = quadraDaLinha(linha);
  final disponibilidades =
      (linha['disponibilidades'] as List<dynamic>?) ?? const [];
  return Quadra(
    id: base.id,
    nome: base.nome,
    descricao: base.descricao,
    ativa: base.ativa,
    janelas: [
      for (final item in disponibilidades.cast<Map<String, dynamic>>())
        JanelaFuncionamento(
          diaSemana: (item['dia_semana'] as num).toInt(),
          horaInicio: (item['hora_inicio'] as num).toInt(),
          horaFim: (item['hora_fim'] as num).toInt(),
        ),
    ]..sort((a, b) => a.diaSemana.compareTo(b.diaSemana)),
  );
}

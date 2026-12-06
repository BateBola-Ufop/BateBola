import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/utils/data_hora.dart';
import '../../agendamento/data/agendamento_supabase.dart';
import '../../agendamento/data/dados_simulados.dart';
import '../domain/quadra.dart';

const _colunasEndereco = {
  'rua',
  'numero',
  'complemento',
  'bairro',
  'cidade',
  'uf',
  'cep',
};

String _somenteDigitos(String valor) => valor.replaceAll(RegExp(r'\D'), '');

class EnderecoQuadraSchemaAusenteException implements Exception {
  const EnderecoQuadraSchemaAusenteException();

  String get mensagem =>
      'Aplique a migration 20261206050000_enderecos_quadras.sql para salvar '
      'o endereço da quadra.';
}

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

  /// Cadastra uma quadra ativa, com a [foto] se houver, e devolve o id dela.
  /// Lança [NomeQuadraEmUsoException].
  Future<String> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    String rua = '',
    String numero = '',
    String complemento = '',
    String bairro = '',
    String cidade = '',
    String uf = '',
    String cep = '',
  });

  /// Troca nome, descrição e janelas. Com [foto], troca a foto; com
  /// [removerFoto], volta à foto padrão; sem nenhum dos dois, mantém a foto.
  /// Lança [NomeQuadraEmUsoException].
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    bool removerFoto = false,
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
  });

  /// Remove a quadra (exclusão lógica): ela some da lista do cliente e do
  /// painel, mas o histórico de agendamentos e o relatório continuam intactos.
  Future<void> remover({required String id});

  /// Quantidade de agendamentos de hoje em diante nesta quadra.
  Future<int> contarReservasFuturas({required String id});

  /// Datas bloqueadas para novas reservas nesta quadra.
  Future<List<DateTime>> datasBloqueadas(String quadraId);

  /// Bloqueia o dia inteiro sem cancelar reservas já existentes.
  Future<void> bloquearData({required String quadraId, required DateTime data});

  /// Remove o bloqueio do dia para permitir novas reservas.
  Future<void> desbloquearData({
    required String quadraId,
    required DateTime data,
  });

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
  Future<String> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    String rua = '',
    String numero = '',
    String complemento = '',
    String bairro = '',
    String cidade = '',
    String uf = '',
    String cep = '',
  }) async {
    if (DadosSimulados.nomeEmUso(nome)) throw const NomeQuadraEmUsoException();
    // Sem Storage, a foto fica na memória como `data:` URL.
    final quadra = DadosSimulados.cadastrarQuadra(
      nome: nome,
      descricao: descricao,
      janelas: janelas,
      fotoUrl: foto?.dataUrl,
      rua: rua.trim(),
      numero: numero.trim(),
      complemento: complemento.trim(),
      bairro: bairro.trim(),
      cidade: cidade.trim(),
      uf: uf.trim().toUpperCase(),
      cep: _somenteDigitos(cep),
    );
    return quadra.id;
  }

  @override
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    bool removerFoto = false,
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
  }) async {
    if (DadosSimulados.nomeEmUso(nome, ignorarId: id)) {
      throw const NomeQuadraEmUsoException();
    }
    DadosSimulados.editarQuadra(
      id: id,
      nome: nome,
      descricao: descricao,
      janelas: janelas,
      fotoUrl: foto?.dataUrl,
      removerFoto: removerFoto,
      rua: rua?.trim(),
      numero: numero?.trim(),
      complemento: complemento?.trim(),
      bairro: bairro?.trim(),
      cidade: cidade?.trim(),
      uf: uf?.trim().toUpperCase(),
      cep: cep == null ? null : _somenteDigitos(cep),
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
  Future<List<DateTime>> datasBloqueadas(String quadraId) async =>
      DadosSimulados.datasBloqueadas(quadraId);

  @override
  Future<void> bloquearData({
    required String quadraId,
    required DateTime data,
  }) async {
    DadosSimulados.bloquearData(id: quadraId, data: data);
  }

  @override
  Future<void> desbloquearData({
    required String quadraId,
    required DateTime data,
  }) async {
    DadosSimulados.desbloquearData(id: quadraId, data: data);
  }

  @override
  Future<void> alterarSituacao({
    required String id,
    required bool ativa,
  }) async {
    DadosSimulados.alterarSituacao(id: id, ativa: ativa);
  }
}

/// Grava em `quadras` e `disponibilidades` com as policies do proprietário.
/// As fotos vão para o bucket público `quadras` do Storage
/// (migration `20261205210000_quadras_foto.sql`).
class QuadrasSupabase implements QuadrasRepositorio {
  QuadrasSupabase([SupabaseClient? cliente]) : _cliente = cliente;

  final SupabaseClient? _cliente;

  SupabaseClient get _db => _cliente ?? Supabase.instance.client;

  /// Bucket do Storage com as fotos das quadras.
  static const bucketFotos = 'quadras';

  static String _colunas(String foto) =>
      'id, nome, descricao, ativa$foto, '
      'disponibilidades(dia_semana, hora_inicio, hora_fim)';

  /// Id do proprietário logado. O RLS também deixa o proprietário ler as
  /// quadras ativas dos outros espaços (a leitura pública), então o painel
  /// filtra pelo dono (T68).
  String get _dono => _db.auth.currentUser?.id ?? '';

  @override
  Future<List<Quadra>> todas() async {
    final linhas = await comColunasOpcionais(
      (foto) => _db
          .from('quadras')
          .select(_colunas(foto))
          .eq('proprietario_id', _dono)
          .isFilter('excluida_em', null)
          .order('nome', ascending: true),
    );
    return [for (final linha in linhas) quadraComJanelas(linha)];
  }

  @override
  Future<Quadra?> buscar(String id) async {
    final linha = await comColunasOpcionais(
      (foto) => _db
          .from('quadras')
          .select(_colunas(foto))
          .eq('id', id)
          .eq('proprietario_id', _dono)
          .isFilter('excluida_em', null)
          .maybeSingle(),
    );
    return linha == null ? null : quadraComJanelas(linha);
  }

  @override
  Future<String> cadastrar({
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    String rua = '',
    String numero = '',
    String complemento = '',
    String bairro = '',
    String cidade = '',
    String uf = '',
    String cep = '',
  }) async {
    final Map<String, dynamic> linha;
    try {
      linha = await _semEnderecoSeFaltar({
        'nome': nome,
        'descricao': descricao,
        ..._endereco(
          rua: rua,
          numero: numero,
          complemento: complemento,
          bairro: bairro,
          cidade: cidade,
          uf: uf,
          cep: cep,
        ),
      }, (dados) => _db.from('quadras').insert(dados).select('id').single());
    } on PostgrestException catch (erro) {
      throw _traduzir(erro);
    }
    final id = linha['id'] as String;
    await _gravarJanelas(id, janelas);
    if (foto != null) await _gravarFoto(id, foto);
    return id;
  }

  @override
  Future<void> editar({
    required String id,
    required String nome,
    required String descricao,
    required List<JanelaFuncionamento> janelas,
    FotoQuadra? foto,
    bool removerFoto = false,
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
  }) async {
    try {
      await _semEnderecoSeFaltar({
        'nome': nome,
        'descricao': descricao,
        if (removerFoto && foto == null) 'foto_url': null,
        ..._endereco(
          rua: rua,
          numero: numero,
          complemento: complemento,
          bairro: bairro,
          cidade: cidade,
          uf: uf,
          cep: cep,
        ),
      }, (dados) => _db.from('quadras').update(dados).eq('id', id));
    } on PostgrestException catch (erro) {
      throw _traduzir(erro);
    }
    // As janelas são trocadas inteiras: apaga as antigas e grava as novas.
    await _db.from('disponibilidades').delete().eq('quadra_id', id);
    await _gravarJanelas(id, janelas);
    if (foto != null) await _gravarFoto(id, foto);
  }

  /// Campos de endereço como o banco guarda: vazios viram `null` e a UF fica
  /// em maiúsculas; o CEP é salvo só com dígitos.
  static Map<String, dynamic> _endereco({
    String? rua,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
  }) => {
    if (rua != null) 'rua': _opcional(rua),
    if (numero != null) 'numero': _opcional(numero),
    if (complemento != null) 'complemento': _opcional(complemento),
    if (bairro != null) 'bairro': _opcional(bairro),
    if (cidade != null) 'cidade': _opcional(cidade),
    if (uf != null) 'uf': _opcional(uf.toUpperCase()),
    if (cep != null) 'cep': _opcional(_somenteDigitos(cep)),
  };

  static String? _opcional(String valor) {
    final texto = valor.trim();
    return texto.isEmpty ? null : texto;
  }

  /// Grava [dados]; se a migration de endereço ainda não foi aplicada, repete
  /// a operação sem as colunas opcionais.
  static Future<T> _semEnderecoSeFaltar<T>(
    Map<String, dynamic> dados,
    Future<T> Function(Map<String, dynamic> dados) gravar,
  ) async {
    try {
      return await gravar(dados);
    } on PostgrestException catch (erro) {
      final temEndereco = dados.keys.any(_colunasEndereco.contains);
      if (erro.code != '42703' || !temEndereco) rethrow;
      final temDadosDeEndereco = dados.entries.any(
        (entrada) =>
            _colunasEndereco.contains(entrada.key) && entrada.value != null,
      );
      if (temDadosDeEndereco) {
        throw const EnderecoQuadraSchemaAusenteException();
      }
      return gravar(
        {...dados}
          ..remove('rua')
          ..remove('numero')
          ..remove('complemento')
          ..remove('bairro')
          ..remove('cidade')
          ..remove('uf')
          ..remove('cep'),
      );
    }
  }

  /// Envia a foto para o Storage e grava o endereço público na quadra. O
  /// nome do arquivo muda a cada envio, para o navegador não mostrar a foto
  /// antiga guardada em cache.
  Future<void> _gravarFoto(String quadraId, FotoQuadra foto) async {
    final caminho =
        '$quadraId/${DateTime.now().millisecondsSinceEpoch}.${foto.extensao}';
    final storage = _db.storage.from(bucketFotos);
    await storage.uploadBinary(
      caminho,
      foto.bytes,
      fileOptions: FileOptions(contentType: foto.tipo, upsert: true),
    );
    await _db
        .from('quadras')
        .update({'foto_url': storage.getPublicUrl(caminho)})
        .eq('id', quadraId);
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
  Future<List<DateTime>> datasBloqueadas(String quadraId) async {
    final linhas = await _db
        .from('bloqueios_quadras')
        .select('data')
        .eq('quadra_id', quadraId)
        .order('data');
    return [
      for (final linha in linhas) DateTime.parse(linha['data'] as String),
    ];
  }

  @override
  Future<void> bloquearData({
    required String quadraId,
    required DateTime data,
  }) async {
    await _db.from('bloqueios_quadras').insert({
      'quadra_id': quadraId,
      'data': dataDoBanco(data),
    });
  }

  @override
  Future<void> desbloquearData({
    required String quadraId,
    required DateTime data,
  }) async {
    await _db
        .from('bloqueios_quadras')
        .delete()
        .eq('quadra_id', quadraId)
        .eq('data', dataDoBanco(data));
  }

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
    fotoUrl: base.fotoUrl,
    rua: base.rua,
    numero: base.numero,
    complemento: base.complemento,
    bairro: base.bairro,
    cidade: base.cidade,
    uf: base.uf,
    cep: base.cep,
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

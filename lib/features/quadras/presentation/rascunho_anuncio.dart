import 'dart:convert';

import '../../../core/utils/armazenamento/armazenamento_local.dart';
import '../../auth/data/autenticacao.dart';
import '../domain/endereco.dart';
import 'widgets/editor_janelas.dart';

/// Rascunho do "Anunciar minha quadra", guardado neste navegador por
/// "Salvar e sair" e restaurado ao reabrir o cadastro. A foto não entra no
/// rascunho (é grande demais para o armazenamento do navegador).
class RascunhoAnuncio {
  const RascunhoAnuncio({
    required this.nome,
    required this.descricao,
    required this.endereco,
    required this.dias,
    required this.etapa,
    required this.concluidas,
  });

  final String nome;
  final String descricao;
  final Endereco endereco;
  final List<DiaFuncionamento> dias;

  /// Índice da etapa em que a pessoa parou e das etapas já concluídas.
  final int etapa;
  final List<int> concluidas;

  /// Um rascunho por conta de proprietário neste navegador.
  static String get _chave =>
      'batebola.rascunho_anuncio.${Autenticacao.atual.email ?? ''}';

  static RascunhoAnuncio? ler() {
    final texto = lerLocal(_chave);
    if (texto == null || texto.isEmpty) return null;
    try {
      return RascunhoAnuncio._deJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      // Rascunho de outra versão ou corrompido: começa do zero.
      return null;
    }
  }

  void gravar() => gravarLocal(_chave, jsonEncode(_paraJson()));

  /// Não há como remover a chave: um texto vazio vale como "sem rascunho".
  static void apagar() => gravarLocal(_chave, '');

  Map<String, dynamic> _paraJson() => {
    'nome': nome,
    'descricao': descricao,
    'endereco': {
      'rua': endereco.rua,
      'numero': endereco.numero,
      'complemento': endereco.complemento,
      'bairro': endereco.bairro,
      'cidade': endereco.cidade,
      'uf': endereco.uf,
      'cep': endereco.cep,
    },
    'dias': [
      for (final dia in dias)
        {'aberto': dia.aberto, 'inicio': dia.inicio, 'fim': dia.fim},
    ],
    'etapa': etapa,
    'concluidas': concluidas,
  };

  static RascunhoAnuncio _deJson(Map<String, dynamic> json) {
    final e = json['endereco'] as Map<String, dynamic>;
    final dias = [
      for (final d in json['dias'] as List<dynamic>)
        (
          aberto: (d as Map<String, dynamic>)['aberto'] as bool,
          inicio: (d['inicio'] as num).toInt(),
          fim: (d['fim'] as num).toInt(),
        ),
    ];
    if (dias.length != 7) throw const FormatException('dias');
    return RascunhoAnuncio(
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
      endereco: Endereco(
        rua: e['rua'] as String,
        numero: e['numero'] as String,
        complemento: e['complemento'] as String,
        bairro: e['bairro'] as String,
        cidade: e['cidade'] as String,
        uf: e['uf'] as String,
        cep: e['cep'] as String,
      ),
      dias: dias,
      etapa: (json['etapa'] as num).toInt(),
      concluidas: [
        for (final i in json['concluidas'] as List<dynamic>) (i as num).toInt(),
      ],
    );
  }
}

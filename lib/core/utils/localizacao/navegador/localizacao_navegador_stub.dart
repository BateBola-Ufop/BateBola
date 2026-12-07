import '../servico_localizacao.dart';

/// Fora da web não há `navigator.geolocation`.
Future<Posicao> obterPosicao() async =>
    throw const FalhaLocalizacao(MotivoFalhaLocalizacao.indisponivel);

/// Fora da web não há `fetch`.
Future<Object?> buscarJson(Uri endereco) async =>
    throw const FalhaLocalizacao(MotivoFalhaLocalizacao.semConexao);

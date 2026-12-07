import 'navegador/localizacao_navegador.dart';

/// Por que não foi possível descobrir a cidade da pessoa.
enum MotivoFalhaLocalizacao {
  /// A pessoa (ou o navegador) não deu permissão.
  negada,

  /// O aparelho não informou a posição a tempo.
  tempoEsgotado,

  /// O navegador não tem localização ou não conseguiu a posição.
  indisponivel,

  /// Sem internet, ou o serviço de endereços não respondeu.
  semConexao,

  /// A posição veio, mas não corresponde a uma cidade conhecida.
  cidadeNaoEncontrada,
}

/// Falha ao descobrir a cidade, com o [motivo].
class FalhaLocalizacao implements Exception {
  const FalhaLocalizacao(this.motivo);

  final MotivoFalhaLocalizacao motivo;

  @override
  String toString() => 'FalhaLocalizacao(${motivo.name})';
}

/// Posição do aparelho, em graus.
typedef Posicao = ({double latitude, double longitude});

/// Cidade e UF onde a pessoa está.
typedef CidadeAtual = ({String cidade, String uf});

/// Texto da cidade no formato dos cartões de quadra ("Ouro Preto - MG").
String textoCidade(CidadeAtual local) =>
    local.uf.isEmpty ? local.cidade : '${local.cidade} - ${local.uf}';

/// Descobre a cidade onde a pessoa está, para o link "Usar minha
/// localização". As telas usam só esta interface; os testes trocam o
/// [atual] por um falso.
abstract class ServicoLocalizacao {
  const ServicoLocalizacao();

  /// Serviço usado pelas telas: a posição do navegador e a geocodificação
  /// reversa da BigDataCloud (gratuita, sem chave).
  static ServicoLocalizacao atual = const ServicoLocalizacaoNavegador();

  /// Cidade atual. Lança [FalhaLocalizacao] quando não consegue.
  Future<CidadeAtual> cidadeAtual();
}

/// Implementação real: pede a posição ao navegador
/// (`navigator.geolocation`) e converte em cidade e UF.
class ServicoLocalizacaoNavegador extends ServicoLocalizacao {
  const ServicoLocalizacaoNavegador();

  /// Endereço do serviço de geocodificação reversa (sem chave, com CORS).
  static Uri enderecoGeocodificacao(Posicao posicao) =>
      Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
        'latitude': '${posicao.latitude}',
        'longitude': '${posicao.longitude}',
        'localityLanguage': 'pt',
      });

  @override
  Future<CidadeAtual> cidadeAtual() async {
    final posicao = await obterPosicao();
    final json = await buscarJson(enderecoGeocodificacao(posicao));
    final cidade = cidadeDaResposta(json);
    if (cidade == null) {
      throw const FalhaLocalizacao(MotivoFalhaLocalizacao.cidadeNaoEncontrada);
    }
    return cidade;
  }
}

/// Lê cidade e UF da resposta da BigDataCloud. Devolve `null` se não houver
/// cidade. A UF só é preenchida no Brasil (`principalSubdivisionCode`
/// "BR-MG" vira "MG").
CidadeAtual? cidadeDaResposta(Object? json) {
  if (json is! Map) return null;
  String texto(String campo) {
    final valor = json[campo];
    return valor is String ? valor.trim() : '';
  }

  final cidade = texto('city').isNotEmpty ? texto('city') : texto('locality');
  if (cidade.isEmpty) return null;
  final codigo = texto('principalSubdivisionCode');
  final uf = texto('countryCode').toUpperCase() == 'BR' && codigo.contains('-')
      ? codigo.split('-').last.toUpperCase()
      : '';
  return (cidade: cidade, uf: uf);
}

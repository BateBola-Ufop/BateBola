/// Estados brasileiros: sigla (como o banco guarda) e nome (como o Figma
/// mostra no campo "Estado").
const estadosBrasileiros = {
  'AC': 'Acre',
  'AL': 'Alagoas',
  'AP': 'Amapá',
  'AM': 'Amazonas',
  'BA': 'Bahia',
  'CE': 'Ceará',
  'DF': 'Distrito Federal',
  'ES': 'Espírito Santo',
  'GO': 'Goiás',
  'MA': 'Maranhão',
  'MT': 'Mato Grosso',
  'MS': 'Mato Grosso do Sul',
  'MG': 'Minas Gerais',
  'PA': 'Pará',
  'PB': 'Paraíba',
  'PR': 'Paraná',
  'PE': 'Pernambuco',
  'PI': 'Piauí',
  'RJ': 'Rio de Janeiro',
  'RN': 'Rio Grande do Norte',
  'RS': 'Rio Grande do Sul',
  'RO': 'Rondônia',
  'RR': 'Roraima',
  'SC': 'Santa Catarina',
  'SP': 'São Paulo',
  'SE': 'Sergipe',
  'TO': 'Tocantins',
};

/// Endereço da quadra (colunas `rua`, `numero`, `complemento`, `bairro`,
/// `cidade`, `uf` e `cep` de `quadras`). Campos não informados ficam vazios.
class Endereco {
  const Endereco({
    this.rua = '',
    this.numero = '',
    this.complemento = '',
    this.bairro = '',
    this.cidade = '',
    this.uf = '',
    this.cep = '',
  });

  /// Lê o endereço de uma linha de `quadras` (colunas ausentes ficam vazias).
  factory Endereco.daLinha(Map<String, dynamic> linha) {
    String texto(String coluna) => ((linha[coluna] as String?) ?? '').trim();
    return Endereco(
      rua: texto('rua'),
      numero: texto('numero'),
      complemento: texto('complemento'),
      bairro: texto('bairro'),
      cidade: texto('cidade'),
      uf: texto('uf'),
      cep: texto('cep'),
    );
  }

  /// Colunas do endereço em `quadras`.
  static const colunas = [
    'rua',
    'numero',
    'complemento',
    'bairro',
    'cidade',
    'uf',
    'cep',
  ];

  final String rua;
  final String numero;
  final String complemento;
  final String bairro;
  final String cidade;

  /// Sigla do estado ("MG").
  final String uf;

  /// Só os 8 dígitos.
  final String cep;

  /// Sem espaços nas pontas, UF em maiúsculas e CEP só com dígitos.
  Endereco limpo() => Endereco(
    rua: rua.trim(),
    numero: numero.trim(),
    complemento: complemento.trim(),
    bairro: bairro.trim(),
    cidade: cidade.trim(),
    uf: uf.trim().toUpperCase(),
    cep: cep.replaceAll(RegExp(r'\D'), ''),
  );

  /// Como o banco guarda: campo vazio vira `null` (as verificações do banco
  /// recusam texto vazio).
  Map<String, String?> paraBanco() {
    final e = limpo();
    String? ou(String valor) => valor.isEmpty ? null : valor;
    return {
      'rua': ou(e.rua),
      'numero': ou(e.numero),
      'complemento': ou(e.complemento),
      'bairro': ou(e.bairro),
      'cidade': ou(e.cidade),
      'uf': ou(e.uf),
      'cep': ou(e.cep),
    };
  }

  bool get vazio => paraBanco().values.every((valor) => valor == null);

  /// Nome do estado ("Minas Gerais"); vazio se a UF não for conhecida.
  String get nomeEstado => estadosBrasileiros[uf.trim().toUpperCase()] ?? '';

  /// "João Monlevade - MG", só a cidade ou só a UF; vazio sem nenhum dos dois.
  String get localidade => [
    if (cidade.trim().isNotEmpty) cidade.trim(),
    if (uf.trim().isNotEmpty) uf.trim().toUpperCase(),
  ].join(' - ');

  /// "35930-060"; o CEP como veio se não tiver 8 dígitos.
  String get cepFormatado {
    final digitos = cep.replaceAll(RegExp(r'\D'), '');
    if (digitos.length != 8) return cep.trim();
    return '${digitos.substring(0, 5)}-${digitos.substring(5)}';
  }

  /// "Rua das Quadras, 120 - Entrada pela portaria principal".
  String get linhaRua {
    final e = limpo();
    final rua = [
      if (e.rua.isNotEmpty) e.rua,
      if (e.numero.isNotEmpty) e.numero,
    ].join(', ');
    return [
      if (rua.isNotEmpty) rua,
      if (e.complemento.isNotEmpty) e.complemento,
    ].join(' - ');
  }

  /// "Novo Horizonte, João Monlevade - MG, CEP 35930-060".
  String get linhaCidade => [
    if (bairro.trim().isNotEmpty) bairro.trim(),
    if (localidade.isNotEmpty) localidade,
    if (cep.trim().isNotEmpty) 'CEP $cepFormatado',
  ].join(', ');

  /// Endereço completo em uma linha.
  String get completo => [
    if (linhaRua.isNotEmpty) linhaRua,
    if (linhaCidade.isNotEmpty) linhaCidade,
  ].join(' · ');
}

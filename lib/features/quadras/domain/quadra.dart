import 'dart:typed_data';

import 'endereco.dart';

export 'endereco.dart';

/// Janela de funcionamento de uma quadra em um dia da semana.
class JanelaFuncionamento {
  const JanelaFuncionamento({
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFim,
  });

  /// 0 = domingo até 6 = sábado (mesma convenção de `DateTime.weekday % 7`).
  final int diaSemana;

  final int horaInicio;

  /// Exclusiva: horaFim 18 libera o horário até as 17h.
  final int horaFim;
}

/// Quadra de tênis cadastrada pelo proprietário.
class Quadra {
  const Quadra({
    required this.id,
    required this.nome,
    required this.descricao,
    this.ativa = true,
    this.janelas = const [],
    this.nomeEspaco = '',
    this.fotoUrl,
    this.endereco = const Endereco(),
  });

  final String id;
  final String nome;
  final String descricao;

  /// Quadras desativadas não aparecem para o cliente.
  final bool ativa;

  /// Horários de funcionamento por dia da semana. Só os horários dentro de
  /// uma dessas janelas podem ser reservados (T23).
  final List<JanelaFuncionamento> janelas;

  /// Nome do espaço do proprietário, mostrado ao cliente para diferenciar
  /// quadras de espaços diferentes (T68). Vazio quando não foi informado.
  final String nomeEspaco;

  /// Endereço da foto enviada pelo proprietário; `null` usa a foto padrão.
  final String? fotoUrl;

  /// Endereço informado pelo proprietário (etapa "Localização" do anúncio).
  /// Vazio nas quadras cadastradas antes dele.
  final Endereco endereco;

  /// Cidade e estado (sigla), usados na busca por localização.
  String get cidade => endereco.cidade;
  String get uf => endereco.uf;

  /// Atalhos para as outras partes do endereço.
  String get rua => endereco.rua;
  String get numero => endereco.numero;
  String get complemento => endereco.complemento;
  String get bairro => endereco.bairro;
  String get cep => endereco.cep;

  /// "João Monlevade - MG", só a cidade ou só a UF; vazio sem nenhum dos dois.
  String get localidade => endereco.localidade;

  /// Se a quadra fica no local digitado na busca ("ouro preto", "MG",
  /// "Ouro Preto, MG", "minas gerais"...). Ignora acentos e maiúsculas; busca vazia aceita
  /// todas.
  bool ficaEm(String busca) {
    final palavras = semAcentos(busca)
        .split(RegExp(r'[\s,\-/]+'))
        .where((p) => p.isNotEmpty);
    if (palavras.isEmpty) return true;
    final local = semAcentos('$cidade $uf ${endereco.nomeEstado}');
    return palavras.every(local.contains);
  }

  /// Cópia com os campos informados trocados.
  Quadra copiar({
    String? nome,
    String? descricao,
    bool? ativa,
    List<JanelaFuncionamento>? janelas,
    String? fotoUrl,
    bool removerFoto = false,
    Endereco? endereco,
  }) => Quadra(
    id: id,
    nome: nome ?? this.nome,
    descricao: descricao ?? this.descricao,
    ativa: ativa ?? this.ativa,
    janelas: janelas ?? this.janelas,
    nomeEspaco: nomeEspaco,
    fotoUrl: fotoUrl ?? (removerFoto ? null : this.fotoUrl),
    endereco: endereco ?? this.endereco,
  );
}

/// Texto em minúsculas e sem acentos, para comparar buscas.
String semAcentos(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final minusculo = texto.toLowerCase();
  final saida = StringBuffer();
  for (final letra in minusculo.split('')) {
    final i = de.indexOf(letra);
    saida.write(i < 0 ? letra : para[i]);
  }
  return saida.toString();
}

/// Foto nova escolhida no formulário, ainda não enviada.
class FotoQuadra {
  const FotoQuadra({required this.bytes, required this.tipo});

  final Uint8List bytes;

  /// Tipo MIME, por exemplo `image/jpeg`.
  final String tipo;

  /// Tipos aceitos (os mesmos do bucket no Supabase).
  static const tiposAceitos = ['image/jpeg', 'image/png', 'image/webp'];

  /// Tamanho máximo: 5 MB.
  static const tamanhoMaximo = 5 * 1024 * 1024;

  /// Extensão do arquivo no Storage.
  String get extensao => switch (tipo) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };

  /// A foto como `data:` URL (usada pelos dados simulados).
  String get dataUrl => UriData.fromBytes(bytes, mimeType: tipo).toString();

  /// Mensagem de erro se o arquivo não puder ser usado; `null` se estiver ok.
  static String? validar({required String tipo, required int tamanho}) {
    if (!tiposAceitos.contains(tipo)) {
      return 'Use uma imagem JPG, PNG ou WebP.';
    }
    if (tamanho > tamanhoMaximo) return 'A imagem deve ter até 5 MB.';
    return null;
  }
}

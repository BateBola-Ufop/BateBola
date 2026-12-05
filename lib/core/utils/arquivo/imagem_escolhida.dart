import 'dart:typed_data';

/// Arquivo de imagem escolhido no aparelho.
class ImagemEscolhida {
  const ImagemEscolhida({
    required this.nome,
    required this.tipo,
    required this.bytes,
  });

  final String nome;

  /// Tipo MIME informado pelo navegador, por exemplo `image/png`.
  final String tipo;
  final Uint8List bytes;
}

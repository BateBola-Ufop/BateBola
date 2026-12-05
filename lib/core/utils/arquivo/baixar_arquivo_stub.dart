import 'dart:typed_data';

/// Fora da web não há download: não faz nada.
void baixarArquivo({
  required String nome,
  required Uint8List bytes,
  required String tipo,
}) {}

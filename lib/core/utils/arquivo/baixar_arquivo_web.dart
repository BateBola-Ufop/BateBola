import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Cria um link temporário para os bytes e clica nele, abrindo o download.
void baixarArquivo({
  required String nome,
  required Uint8List bytes,
  required String tipo,
}) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: tipo));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = nome
    ..style.display = 'none';
  web.document.body?.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}

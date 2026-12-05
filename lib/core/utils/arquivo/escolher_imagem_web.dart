import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'imagem_escolhida.dart';

/// Abre o seletor de arquivos (só imagens) e lê o arquivo escolhido.
/// Devolve `null` se a pessoa cancelar.
Future<ImagemEscolhida?> escolherImagem() async {
  final completer = Completer<ImagemEscolhida?>();
  final entrada = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/jpeg,image/png,image/webp';

  entrada.onchange = (web.Event _) {
    final arquivo = entrada.files?.item(0);
    if (arquivo == null) {
      completer.complete(null);
      return;
    }
    arquivo.arrayBuffer().toDart.then((buffer) {
      completer.complete(
        ImagemEscolhida(
          nome: arquivo.name,
          tipo: arquivo.type,
          bytes: buffer.toDart.asUint8List(),
        ),
      );
    }, onError: completer.completeError);
  }.toJS;
  entrada.oncancel = (web.Event _) {
    if (!completer.isCompleted) completer.complete(null);
  }.toJS;

  entrada.click();
  return completer.future;
}

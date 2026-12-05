/// Abre o seletor de arquivos do navegador para escolher uma imagem. Fora da
/// web não faz nada (devolve `null`), o que mantém os testes rodando na VM.
library;

export 'escolher_imagem_stub.dart'
    if (dart.library.js_interop) 'escolher_imagem_web.dart';
export 'imagem_escolhida.dart';

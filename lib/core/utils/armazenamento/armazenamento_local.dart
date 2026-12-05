/// Guarda textos pequenos no próprio navegador (localStorage), para lembrar
/// dados entre visitas sem login. Fora da web guarda só na memória, o que
/// mantém os testes rodando na VM.
library;

export 'armazenamento_local_stub.dart'
    if (dart.library.js_interop) 'armazenamento_local_web.dart';

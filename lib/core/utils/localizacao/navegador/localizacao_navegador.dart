/// Posição do aparelho e acesso à internet pelo navegador. Fora da web
/// (testes na VM) as funções sempre falham, e as telas caem no campo de
/// cidade.
library;

export 'localizacao_navegador_stub.dart'
    if (dart.library.js_interop) 'localizacao_navegador_web.dart';

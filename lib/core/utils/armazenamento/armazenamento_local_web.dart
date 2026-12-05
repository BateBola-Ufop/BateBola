import 'package:web/web.dart' as web;

/// Valor guardado na [chave], ou `null`. Se o navegador bloquear o
/// localStorage (modo privado restrito), devolve `null`.
String? lerLocal(String chave) {
  try {
    return web.window.localStorage.getItem(chave);
  } catch (_) {
    return null;
  }
}

/// Guarda o [valor] na [chave]. Se o navegador bloquear, não guarda.
void gravarLocal(String chave, String valor) {
  try {
    web.window.localStorage.setItem(chave, valor);
  } catch (_) {}
}

/// Apaga tudo o que foi guardado (só para testes).
void limparLocal() {}

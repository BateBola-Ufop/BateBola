final _memoria = <String, String>{};

/// Valor guardado na [chave], ou `null`.
String? lerLocal(String chave) => _memoria[chave];

/// Guarda o [valor] na [chave].
void gravarLocal(String chave, String valor) => _memoria[chave] = valor;

/// Apaga tudo o que foi guardado (só para testes).
void limparLocal() => _memoria.clear();

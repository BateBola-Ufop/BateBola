/// Baixa um arquivo gerado no próprio app (por exemplo, o CSV do
/// relatório). Na web abre o download do navegador; fora da web não faz
/// nada, o que mantém os testes rodando na VM.
library;

export 'baixar_arquivo_stub.dart'
    if (dart.library.js_interop) 'baixar_arquivo_web.dart';

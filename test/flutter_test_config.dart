import 'dart:async';

import 'package:batebola/core/widgets/app_footer.dart';

/// Configuração comum dos testes: a bola do rodapé fica parada, senão a
/// animação sem fim travaria o `pumpAndSettle` de todas as telas.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppFooter.animar = false;
  await testMain();
}

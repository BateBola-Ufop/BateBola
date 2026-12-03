import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'router/app_router.dart';

/// Raiz da aplicação: tema, idioma e rotas.
class BateBolaApp extends StatefulWidget {
  const BateBolaApp({super.key});

  @override
  State<BateBolaApp> createState() => _BateBolaAppState();
}

class _BateBolaAppState extends State<BateBolaApp> {
  final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'BateBola',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
      // Idioma: português do Brasil (T61). As traduções dos widgets vêm do
      // próprio material_ui.
      locale: const Locale('pt', 'BR'),
      supportedLocales: const <Locale>[Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}

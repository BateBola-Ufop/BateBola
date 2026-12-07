import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';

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
      builder: (context, child) => FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () {
                if (_router.canPop()) {
                  _router.pop();
                } else {
                  _router.go(AppRoutes.quadras);
                }
              },
            },
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      // Idioma: português do Brasil (T61). As traduções dos widgets vêm do
      // próprio material_ui.
      locale: const Locale('pt', 'BR'),
      supportedLocales: const <Locale>[Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}

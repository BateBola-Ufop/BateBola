import 'package:material_ui/material_ui.dart';

/// Raiz da aplicação. Rotas e tema entram aqui nas próximas tasks.
class BateBolaApp extends StatelessWidget {
  const BateBolaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BateBola',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: const _EmConstrucao(),
    );
  }
}

class _EmConstrucao extends StatelessWidget {
  const _EmConstrucao();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('BateBola', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Agendamento de quadras de tênis', style: textTheme.bodyLarge),
            const SizedBox(height: 4),
            Text('Em construção', style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

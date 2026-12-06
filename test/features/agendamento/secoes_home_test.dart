import 'package:batebola/features/agendamento/presentation/widgets/secoes_home.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrir(WidgetTester tester, {required bool semMovimento}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: semMovimento),
          child: const Scaffold(
            body: SingleChildScrollView(child: SecoesHome()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _opacidadeDaFrase(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.text('O PRÓXIMO ENCONTRO TEM LUGAR MARCADO.'),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('mostra as seções "Sobre", passos e chamada final', (
    tester,
  ) async {
    await _abrir(tester, semMovimento: false);

    expect(find.text('SOBRE O BATEBOLA'), findsOneWidget);
    expect(find.text('Encontre. Combine. Jogue.'), findsOneWidget);
    expect(find.text('Encontre sua quadra'), findsOneWidget);
    expect(find.text('Reservar próximo jogo'), findsOneWidget);
    // A frase só aparece depois da chuva, que a rolagem dispara.
    expect(_opacidadeDaFrase(tester), 0);
  });

  testWidgets('com "reduzir movimento", a frase já aparece sem animação', (
    tester,
  ) async {
    await _abrir(tester, semMovimento: true);

    expect(_opacidadeDaFrase(tester), 1);
  });
}

import 'package:batebola/core/widgets/animacao_modal.dart';
import 'package:batebola/core/widgets/app_alert_box.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrir(
  WidgetTester tester, {
  bool reduzirMovimento = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: reduzirMovimento),
        child: child!,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => mostrarAlerta(
            context,
            titulo: 'Aviso',
            mensagem: 'Mensagem',
            rotuloPrincipal: 'Ok',
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pump();
}

double _opacidade(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(AppAlertBox),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('o modal aparece com fade e crescendo, e some ao fechar', (
    tester,
  ) async {
    await _abrir(tester);

    // No meio da entrada: meio transparente e um pouco menor.
    await tester.pump(duracaoModal ~/ 3);
    expect(_opacidade(tester), inExclusiveRange(0, 1));
    final escala = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.byType(AppAlertBox),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(escala.scale.value, inExclusiveRange(0.94, 1));

    // No fim: opaco e no tamanho normal.
    await tester.pumpAndSettle();
    expect(_opacidade(tester), 1);
    expect(escala.scale.value, 1);

    // Fechar também anima e depois tira o modal da tela.
    await tester.tap(find.text('Fechar'));
    await tester.pump(duracaoModal ~/ 3);
    expect(find.byType(AppAlertBox), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(AppAlertBox), findsNothing);
  });

  testWidgets('com "reduzir movimento", o modal só faz o fade', (tester) async {
    await _abrir(tester, reduzirMovimento: true);
    await tester.pump(duracaoModal ~/ 3);

    expect(
      find.ancestor(
        of: find.byType(AppAlertBox),
        matching: find.byType(ScaleTransition),
      ),
      findsNothing,
    );
    expect(_opacidade(tester), inExclusiveRange(0, 1));
  });
}

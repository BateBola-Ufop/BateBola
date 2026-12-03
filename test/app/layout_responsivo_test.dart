import 'package:batebola/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(WidgetTester tester, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a raiz abre a lista de quadras', (tester) async {
    await _abrirApp(tester, const Size(1440, 900));

    expect(find.text('Reserve uma quadra de tênis'), findsOneWidget);
  });

  testWidgets('computador (1440 px): menu no topo, sem botão de gaveta', (
    tester,
  ) async {
    await _abrirApp(tester, const Size(1440, 900));

    expect(find.byKey(const ValueKey('nav:/quadras')), findsOneWidget);
    expect(find.byKey(const Key('menu-button')), findsNothing);
  });

  testWidgets('celular (360 px): menu vira gaveta', (tester) async {
    await _abrirApp(tester, const Size(360, 800));

    expect(find.byKey(const Key('menu-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav:/quadras')), findsNothing);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('drawer:/quadras')), findsOneWidget);
  });
}

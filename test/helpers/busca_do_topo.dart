import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Rolagem vertical da página.
Finder rolagemDaPagina() => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// Nas telas com filtros de quadras, a busca do topo só aparece depois que
/// eles saem de vista: rola a página até ela aparecer.
Future<void> rolarAteABuscaDoTopo(WidgetTester tester) async {
  final busca = find.byKey(const Key('busca-topo'));
  for (var i = 0; i < 12 && busca.evaluate().isEmpty; i++) {
    await tester.drag(rolagemDaPagina(), const Offset(0, -250));
    await tester.pumpAndSettle();
  }
  expect(busca, findsOneWidget);
}

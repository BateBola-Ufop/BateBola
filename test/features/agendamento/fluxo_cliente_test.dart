import 'package:batebola/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista só as quadras ativas', (tester) async {
    await _abrirApp(tester);

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Quadra 2'), findsOneWidget);
    expect(find.text('Quadra 3'), findsNothing);
  });

  testWidgets('fluxo completo: quadra, horário, dados e confirmação', (
    tester,
  ) async {
    await _abrirApp(tester);

    await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
    await tester.pumpAndSettle();
    expect(find.text('Horários livres'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hora-8')));
    await tester.pumpAndSettle();
    expect(find.text('Confirme sua reserva'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Maria da Silva');
    await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
    await tester.tap(find.text('Confirmar reserva'));
    await tester.pumpAndSettle();

    expect(find.text('Reserva confirmada'), findsOneWidget);
    expect(find.textContaining('Maria da Silva'), findsOneWidget);
  });

  testWidgets('recusa a reserva sem nome e sem telefone', (tester) async {
    await _abrirApp(tester);

    await tester.tap(find.byKey(const ValueKey('ver-horarios-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hora-8')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar reserva'));
    await tester.pumpAndSettle();

    expect(find.text('Informe seu nome completo'), findsOneWidget);
    expect(find.text('Informe o telefone'), findsOneWidget);
    expect(find.text('Reserva confirmada'), findsNothing);
  });
}

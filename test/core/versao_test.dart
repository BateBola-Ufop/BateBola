import 'package:batebola/app/app.dart';
import 'package:batebola/core/versao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('rotuloVersao', () {
    test('mostra a versão e o commit publicados', () {
      expect(
        rotuloVersao(versao: '1.0.0', commit: 'a1b2c3d'),
        'Versão 1.0.0 (a1b2c3d)',
      );
    });

    test('sem commit mostra só a versão', () {
      expect(rotuloVersao(versao: '1.0.0', commit: ''), 'Versão 1.0.0');
    });

    test('rodando na máquina, sem --dart-define, a versão é "dev"', () {
      expect(rotuloVersao(), 'Versão dev');
    });
  });

  testWidgets('o rodapé mostra a versão', (tester) async {
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('rodape-versao')), findsOneWidget);
    expect(find.text('Versão dev'), findsOneWidget);
  });
}

import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/data_hora.dart';
import 'package:batebola/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('Formatters', () {
    test('date usa dd/MM/aaaa', () {
      expect(Formatters.date(DateTime(2026, 12, 2)), '02/12/2026');
      expect(Formatters.date(null), '');
    });

    test('dateLong escreve por extenso em português', () {
      expect(
        Formatters.dateLong(DateTime(2026, 12, 2)),
        'quarta-feira, 2 de dezembro de 2026',
      );
    });

    test('phone formata celular (11 dígitos) e fixo (10 dígitos)', () {
      expect(Formatters.phone('31999998888'), '(31) 99999-8888');
      expect(Formatters.phone('3133334444'), '(31) 3333-4444');
    });
  });

  group('hojeEmBrasilia', () {
    test('de madrugada em UTC ainda é o dia anterior em Brasília', () {
      final hoje = hojeEmBrasilia(agora: DateTime.utc(2026, 12, 1, 2));

      expect(hoje, DateTime(2026, 11, 30));
    });

    test('ao meio-dia em UTC é o mesmo dia em Brasília', () {
      final hoje = hojeEmBrasilia(agora: DateTime.utc(2026, 12, 1, 12));

      expect(hoje, DateTime(2026, 12, 1));
    });
  });

  group('agoraEmBrasilia', () {
    test('converte a hora UTC para a hora de Brasília', () {
      final agora = agoraEmBrasilia(agora: DateTime.utc(2026, 12, 1, 2, 30));

      expect(agora, DateTime(2026, 11, 30, 23, 30));
    });
  });

  testWidgets('o app abre em português do Brasil', (tester) async {
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byKey(const Key('logo')));

    expect(Localizations.localeOf(context), const Locale('pt', 'BR'));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Cancelar');
  });
}

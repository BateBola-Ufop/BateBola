import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/core/utils/validators.dart';
import 'package:batebola/core/widgets/app_phone_field.dart';
import 'package:batebola/core/widgets/state_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

void main() {
  group('Validators.phone', () {
    test('aceita celular com DDD', () {
      expect(Validators.phone('(31) 99999-8888'), isNull);
    });

    test('aceita fixo com DDD (10 dígitos), como o banco', () {
      expect(Validators.phone('(31) 3333-4444'), isNull);
    });

    test('recusa vazio, incompleto e longo demais', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('(31) 9999'), isNotNull);
      expect(Validators.phone('319999988889'), isNotNull);
    });

    test('onlyDigits remove a máscara', () {
      expect(Validators.onlyDigits('(31) 99999-8888'), '31999998888');
    });
  });

  group('Validators.nomeCompleto', () {
    test('aceita nome e sobrenome', () {
      expect(Validators.nomeCompleto('Maria Silva'), isNull);
    });

    test('recusa vazio e nome sem sobrenome', () {
      expect(Validators.nomeCompleto(''), isNotNull);
      expect(Validators.nomeCompleto('Maria'), isNotNull);
    });

    test('recusa nome longo demais', () {
      expect(Validators.nomeCompleto('Maria ${'a' * 130}'), isNotNull);
    });
  });

  testWidgets('AppPhoneField aplica a máscara (00) 00000-0000', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(AppPhoneField(controller: controller)));
    await tester.enterText(find.byType(TextFormField), '31999998888');

    expect(controller.text, '(31) 99999-8888');
  });

  testWidgets('LoadingView mostra a mensagem', (tester) async {
    await tester.pumpWidget(_app(const LoadingView()));

    expect(find.text('Carregando...'), findsOneWidget);
  });

  testWidgets('ErrorView chama onRetry ao tocar em Tentar novamente', (
    tester,
  ) async {
    var tentativas = 0;
    await tester.pumpWidget(_app(ErrorView(onRetry: () => tentativas++)));

    await tester.tap(find.text('Tentar novamente'));

    expect(tentativas, 1);
  });

  testWidgets('EmptyView mostra a mensagem', (tester) async {
    await tester.pumpWidget(_app(const EmptyView(message: 'Sem quadras.')));

    expect(find.text('Sem quadras.'), findsOneWidget);
  });
}

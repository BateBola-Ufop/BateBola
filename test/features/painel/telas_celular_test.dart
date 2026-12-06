// Telas do proprietário na largura de celular (390 px): nenhuma pode
// estourar o layout (o teste falha com qualquer erro de overflow).
import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _preencherEndereco(WidgetTester tester) async {
  const endereco = {
    'rua': 'Rua de Teste',
    'numero': '10',
    'complemento': 'Sala 1',
    'bairro': 'Centro',
    'cidade': 'Mariana',
    'uf': 'MG',
    'cep': '35400000',
  };
  for (final entrada in endereco.entries) {
    await tester.enterText(
      find.descendant(
        of: find.byKey(Key('campo-${entrada.key}')),
        matching: find.byType(TextFormField),
      ),
      entrada.value,
    );
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  for (final rota in [
    '/proprietario/quadras',
    '/proprietario/anunciar',
    '/proprietario/quadras/nova',
    '/proprietario/quadras/1/editar',
    '/proprietario/quadras/1/publicada',
    '/proprietario/quadras/1/desativada',
    '/proprietario/agendamentos',
    '/proprietario/agendamentos/seed-7-1-9',
    '/proprietario/relatorios',
    '/proprietario/visao-geral',
  ]) {
    testWidgets('celular: $rota', (tester) async {
      DadosSimulados.reiniciar();
      DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
      Autenticacao.atual = AutenticacaoSimulada(logado: true);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const BateBolaApp());
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byKey(const Key('logo')))).go(rota);
      await tester.pumpAndSettle();
      Autenticacao.atual = AutenticacaoSimulada();
    });
  }
  testWidgets('celular: etapas do anúncio', (tester) async {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/proprietario/quadras/nova');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'X');
    await _preencherEndereco(tester);
    for (var i = 0; i < 3; i++) {
      if (i == 2) {
        await tester.ensureVisible(find.byKey(const Key('todos-os-dias')));
        await tester.tap(find.byKey(const Key('todos-os-dias')));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(const Key('continuar')));
      await tester.tap(find.byKey(const Key('continuar')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('publicar')), findsOneWidget);
    Autenticacao.atual = AutenticacaoSimulada();
  });
}

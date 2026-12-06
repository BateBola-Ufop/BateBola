import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

String _caminho(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

final _modalJogador = find.byKey(const Key('modal-entrada-jogador'));
final _modalProprietario = find.byKey(const Key('modal-acesso-proprietario'));

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    Autenticacao.atual = AutenticacaoSimulada();
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('"Entrar como proprietário" troca o modal "Entrar" pelo acesso '
      'do proprietário e, com o login, abre a área do proprietário', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();

    await _tocar(tester, find.byKey(const Key('entrar-topo')));
    expect(_modalJogador, findsOneWidget);
    expect(find.text('Entrar como proprietário'), findsOneWidget);

    await _tocar(tester, find.byKey(const Key('entrar-como-proprietario')));
    expect(_modalJogador, findsNothing);
    expect(_modalProprietario, findsOneWidget);
    expect(find.byKey(const Key('acesso-entrar')), findsOneWidget);

    await tester.enterText(_campo('acesso-email'), 'dono@exemplo.test');
    await tester.enterText(_campo('acesso-senha'), 'segredo1');
    await _tocar(tester, find.byKey(const Key('acesso-entrar-botao')));

    expect(_modalProprietario, findsNothing);
    expect(_caminho(tester), '/proprietario/quadras');
  });
}

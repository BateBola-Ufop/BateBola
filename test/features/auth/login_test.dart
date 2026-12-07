import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _irPara(WidgetTester tester, String caminho) async {
  final context = tester.element(find.byKey(const Key('logo')));
  GoRouter.of(context).go(caminho);
  await tester.pumpAndSettle();
}

Future<void> _entrar(WidgetTester tester, {required String senha}) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'dona@batebola.test',
  );
  await tester.enterText(find.byType(TextFormField).at(1), senha);
  await tester.tap(find.byKey(const Key('entrar')));
  await tester.pumpAndSettle();
}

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

  testWidgets('T19: sem login, a área do proprietário leva à tela de entrar', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/agendamentos');

    expect(find.text('Entre para gerenciar suas quadras'), findsOneWidget);
    expect(find.byKey(const Key('entrar')), findsOneWidget);
    expect(find.text('Agendamentos'), findsNothing);
  });

  testWidgets('T18: depois de entrar, volta para a página pedida', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    await _entrar(tester, senha: 'senha-de-teste');

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.byKey(const Key('avatar')), findsOneWidget);

    // O menu do avatar mostra o e-mail da conta.
    await tester.tap(find.byKey(const Key('avatar')));
    await tester.pumpAndSettle();
    expect(find.text('dona@batebola.test'), findsOneWidget);
  });

  testWidgets('T18: login recusado mostra a mensagem e continua na tela', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/entrar');

    await _entrar(tester, senha: '123');

    expect(find.text('Não foi possível entrar'), findsOneWidget);
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    expect(Autenticacao.atual.logado, isFalse);
  });

  testWidgets('Enter no campo de senha envia o formulário de login', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/entrar');

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'dona@batebola.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.tap(find.byType(TextFormField).at(1));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('erro-login')), findsOneWidget);
    expect(Autenticacao.atual.logado, isFalse);
  });

  testWidgets('Escape na tela de login volta para a lista de quadras', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/entrar');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Entre para gerenciar suas quadras'), findsNothing);
    expect(find.byKey(const Key('entrar-topo')), findsOneWidget);
  });

  testWidgets('Tab percorre os campos de login na ordem de leitura', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/entrar');

    final email = find.descendant(
      of: find.byType(TextFormField).at(0),
      matching: find.byType(EditableText),
    );
    final senha = find.descendant(
      of: find.byType(TextFormField).at(1),
      matching: find.byType(EditableText),
    );

    for (
      var i = 0;
      i < 30 && !tester.widget<EditableText>(email).focusNode.hasFocus;
      i++
    ) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    expect(tester.widget<EditableText>(email).focusNode.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(tester.widget<EditableText>(senha).focusNode.hasFocus, isTrue);
  });

  testWidgets('T19: sair volta para a tela de entrar', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    await tester.tap(find.byKey(const Key('avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sair')));
    await tester.pumpAndSettle();

    expect(Autenticacao.atual.logado, isFalse);
    expect(find.byKey(const Key('entrar')), findsOneWidget);
  });
}

import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(
  WidgetTester tester, {
  Size tela = const Size(1440, 1000),
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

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

final _modal = find.byKey(const Key('modal-acesso-proprietario'));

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

  testWidgets('"Anunciar minha quadra" abre o login do proprietário, que '
      'leva ao cadastro; ao criar a conta, abre a área do proprietário', (
    tester,
  ) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const Key('anunciar-topo')));
    expect(_modal, findsOneWidget);
    expect(find.text('Gerencie '), findsNothing); // título em duas partes
    expect(find.byKey(const Key('acesso-entrar')), findsOneWidget);
    expect(_caminho(tester), '/quadras');

    // "Não tem uma conta? Clique aqui" troca para o cadastro.
    await _tocar(tester, find.byKey(const Key('ir-para-cadastro-modal')));
    expect(find.byKey(const Key('acesso-cadastro')), findsOneWidget);
    expect(find.text('No mínimo 6 caracteres'), findsOneWidget);

    // Sem dados, mostra os erros e não fecha.
    await _tocar(tester, find.byKey(const Key('acesso-criar-conta')));
    expect(find.text('Informe o nome do espaço'), findsOneWidget);
    expect(_modal, findsOneWidget);

    await tester.enterText(_campo('acesso-espaco'), 'Clube Ouro Preto');
    await tester.enterText(_campo('acesso-email'), 'dono@exemplo.test');
    expect(find.byKey(const ValueKey('regra-senha-6:false')), findsOneWidget);
    await tester.enterText(_campo('acesso-senha'), 'segredo1');
    await tester.pump();
    expect(find.byKey(const ValueKey('regra-senha-6:true')), findsOneWidget);
    await tester.enterText(_campo('acesso-confirmacao'), 'segredo1');
    await _tocar(tester, find.byKey(const Key('acesso-criar-conta')));

    expect(_modal, findsNothing);
    expect(Autenticacao.atual.logado, isTrue);
    expect(_caminho(tester), '/proprietario/quadras/nova');
    // Cabeçalho do proprietário (Figma): logo, busca e avatar.
    expect(find.byKey(const Key('anunciar-topo')), findsNothing);
    expect(find.byKey(const Key('entrar-topo')), findsNothing);
    expect(find.byKey(const Key('busca-topo')), findsOneWidget);
    expect(find.byKey(const Key('avatar')), findsOneWidget);

    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(find.text('Clube Ouro Preto'), findsWidgets);
    expect(find.byKey(const ValueKey('menu:/proprietario/quadras')), findsOne);
  });

  testWidgets('pelo avatar: "Anunciar minha quadra" abre o mesmo login, e '
      'entrar leva à área do proprietário', (tester) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const Key('avatar')));
    await _tocar(tester, find.byKey(const Key('anunciar-avatar')));
    expect(find.byKey(const Key('acesso-entrar')), findsOneWidget);

    await tester.enterText(_campo('acesso-email'), 'dono@exemplo.test');
    await tester.enterText(_campo('acesso-senha'), '123');
    await _tocar(tester, find.byKey(const Key('acesso-entrar-botao')));
    expect(find.byKey(const Key('erro-acesso-proprietario')), findsOneWidget);
    expect(_modal, findsOneWidget);

    await tester.enterText(_campo('acesso-senha'), 'segredo1');
    await _tocar(tester, find.byKey(const Key('acesso-entrar-botao')));
    expect(_modal, findsNothing);
    // CA1: o login leva direto à primeira etapa do cadastro.
    expect(_caminho(tester), '/proprietario/quadras/nova');
    expect(find.text('Vamos conhecer sua quadra'), findsOneWidget);
  });

  testWidgets('"Já tem uma conta? Entrar" volta ao login e fechar não '
      'muda a página', (tester) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const Key('anunciar-topo')));
    await _tocar(tester, find.byKey(const Key('ir-para-cadastro-modal')));
    await _tocar(tester, find.byKey(const Key('ir-para-entrar-modal')));
    expect(find.byKey(const Key('acesso-entrar')), findsOneWidget);

    await tester.tapAt(const Offset(20, 980));
    await tester.pumpAndSettle();
    expect(_modal, findsNothing);
    expect(Autenticacao.atual.logado, isFalse);
    expect(_caminho(tester), '/quadras');
  });

  testWidgets('Escape fecha o modal de acesso do proprietário', (tester) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const Key('anunciar-topo')));
    expect(_modal, findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(_modal, findsNothing);
    expect(_caminho(tester), '/quadras');
  });

  testWidgets('no celular, "Anunciar minha quadra" da gaveta abre o login', (
    tester,
  ) async {
    await _abrirApp(tester, tela: const Size(390, 844));

    await _tocar(tester, find.byKey(const Key('menu-button')));
    await _tocar(
      tester,
      find.byKey(const ValueKey('drawer:/proprietario/quadras/nova')),
    );
    expect(_modal, findsOneWidget);
    expect(_caminho(tester), '/quadras');
  });

  testWidgets('CA1: com login inválido, continua no modal com o erro', (
    tester,
  ) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const Key('anunciar-topo')));
    await tester.enterText(_campo('acesso-email'), 'dono@exemplo.test');
    await tester.enterText(_campo('acesso-senha'), '123');
    await _tocar(tester, find.byKey(const Key('acesso-entrar-botao')));

    expect(find.byKey(const Key('erro-acesso-proprietario')), findsOneWidget);
    expect(_modal, findsOneWidget);
    expect(_caminho(tester), '/quadras');
  });

  testWidgets('CA2: com sessão de proprietário, "Anunciar minha quadra" abre '
      'o cadastro sem o modal', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    // O proprietário logado acha "Anunciar minha quadra" na gaveta (celular)
    // e em "Minhas quadras" (painel_quadras_test).
    await _abrirApp(tester, tela: const Size(390, 844));

    await _tocar(tester, find.byKey(const Key('menu-button')));
    await _tocar(
      tester,
      find.byKey(const ValueKey('drawer:/proprietario/quadras/nova')),
    );

    expect(_modal, findsNothing);
    expect(_caminho(tester), '/proprietario/quadras/nova');
    expect(find.text('Vamos conhecer sua quadra'), findsOneWidget);
  });

  testWidgets('CA3: o endereço antigo pede login e depois abre o cadastro', (
    tester,
  ) async {
    await _abrirApp(tester);

    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/proprietario/anunciar');
    await tester.pumpAndSettle();
    expect(_caminho(tester), '/proprietario/entrar');

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'dono@exemplo.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'segredo1');
    await _tocar(tester, find.byKey(const Key('entrar')));
    expect(_caminho(tester), '/proprietario/quadras/nova');

    // Já logado, o endereço antigo vai direto para o cadastro.
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/proprietario/anunciar');
    await tester.pumpAndSettle();
    expect(_caminho(tester), '/proprietario/quadras/nova');
  });
}

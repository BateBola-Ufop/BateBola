import 'package:batebola/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(WidgetTester tester, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

/// Tela sem filtros de quadras: a busca do topo aparece desde a abertura.
Future<void> _irParaFaleConosco(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byKey(const Key('logo'))))
      .go('/fale-conosco');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a raiz abre a lista de quadras', (tester) async {
    await _abrirApp(tester, const Size(1440, 900));

    expect(find.text('Reserve uma quadra'), findsOneWidget);
  });

  testWidgets('computador (1440 px): busca e "Entrar" no topo, sem gaveta', (
    tester,
  ) async {
    await _abrirApp(tester, const Size(1440, 900));
    await _irParaFaleConosco(tester);

    expect(find.byKey(const Key('busca-topo')), findsOneWidget);
    expect(find.byKey(const Key('entrar-topo')), findsOneWidget);
    expect(find.byKey(const Key('menu-button')), findsNothing);
  });

  testWidgets('a busca fica no centro e encolhe entre os controles', (
    tester,
  ) async {
    await _abrirApp(tester, const Size(1920, 900));
    await _irParaFaleConosco(tester);
    final busca = find.byKey(const Key('busca-topo'));
    expect(tester.getSize(busca).width, 675);
    expect(tester.getCenter(busca).dx, 960);

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    final buscaMenor = tester.getRect(busca);
    expect(buscaMenor.width, lessThan(675));
    expect(buscaMenor.center.dx, 640);
    expect(
      buscaMenor.left,
      greaterThan(tester.getTopRight(find.byKey(const Key('logo'))).dx),
    );
    expect(
      buscaMenor.right,
      lessThan(tester.getTopLeft(find.byKey(const Key('anunciar-topo'))).dx),
    );

    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    final larguraCompacta = tester.getSize(busca).width;
    expect(tester.getCenter(busca).dx, 300);

    tester.view.physicalSize = const Size(520, 800);
    await tester.pumpAndSettle();
    expect(tester.getCenter(busca).dx, 260);
    expect(tester.getSize(busca).width, lessThan(larguraCompacta));
  });

  testWidgets('celular (360 px): menu vira gaveta', (tester) async {
    await _abrirApp(tester, const Size(360, 800));

    expect(find.byKey(const Key('menu-button')), findsOneWidget);
    expect(find.byKey(const Key('busca-topo')), findsNothing);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('drawer:/quadras')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('drawer:/perfil')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('modal-entrada-jogador')), findsOneWidget);
  });

  testWidgets('o avatar de visitante abre Fale conosco', (tester) async {
    await _abrirApp(tester, const Size(1440, 900));
    await tester.tap(find.byKey(const Key('avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Acesse sua conta'), findsOneWidget);
    final entrar = tester.getSize(find.byKey(const Key('entrar-avatar')));
    final contato = tester.getSize(find.byKey(const Key('contato-avatar')));
    expect(entrar.height, 34);
    expect(contato, entrar);
    expect(find.text('Política de privacidade'), findsNothing);
    await tester.tap(find.text('Fale conosco'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir canal do projeto'), findsOneWidget);
  });
}

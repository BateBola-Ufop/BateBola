import 'package:batebola/core/widgets/app_footer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app({VoidCallback? verQuadras, VoidCallback? anunciar}) {
  return MaterialApp(
    home: AcoesRodape(
      onVerQuadras: verQuadras ?? () {},
      onAnunciar: anunciar ?? () {},
      child: const Scaffold(body: SingleChildScrollView(child: AppFooter())),
    ),
  );
}

void _largura(WidgetTester tester, double largura) {
  tester.view.physicalSize = Size(largura, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('os links do rodapé chamam as ações', (tester) async {
    var quadras = 0;
    var anunciar = 0;
    _largura(tester, 1440);
    await tester.pumpWidget(
      _app(verQuadras: () => quadras++, anunciar: () => anunciar++),
    );
    await tester.tap(find.byKey(const Key('rodape-ver-quadras')));
    await tester.tap(find.byKey(const Key('rodape-anunciar')));
    expect([quadras, anunciar], [1, 1]);
    expect(find.byKey(const Key('rodape-versao')), findsOneWidget);
  });

  testWidgets('a quadra estica com a janela e o rodapé cresce', (tester) async {
    _largura(tester, 1440);
    await tester.pumpWidget(_app());
    final normal = tester.getSize(find.byType(AppFooter)).height;
    _largura(tester, 2160);
    await tester.pumpWidget(_app());
    await tester.pump();
    final larga = tester.getSize(find.byType(AppFooter)).height;
    expect(larga, greaterThan(normal));
  });

  testWidgets('cabe em celular sem estourar', (tester) async {
    _largura(tester, 360);
    await tester.pumpWidget(_app());
    expect(tester.takeException(), isNull);
  });
}

import 'package:batebola/app/app.dart';
import 'package:batebola/core/widgets/app_footer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrir(WidgetTester tester, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byKey(const Key('logo'))))
      .go('/fale-conosco');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mostra o fórum, as 7 perguntas e o rodapé', (tester) async {
    await _abrir(tester, const Size(1440, 900));

    expect(find.text('Fórum do BateBola no GitHub'), findsOneWidget);
    expect(find.byKey(const Key('abrir-forum')), findsOneWidget);
    expect(find.text('Para jogadores'), findsOneWidget);
    expect(find.text('Para proprietários de quadras'), findsOneWidget);
    expect(find.byType(AppFooter, skipOffstage: false), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is InkWell && w.key.toString().contains('pergunta-'),
        skipOffstage: false,
      ),
      findsNWidgets(7),
    );
  });

  testWidgets('a pergunta abre e fecha a resposta', (tester) async {
    await _abrir(tester, const Size(1440, 900));
    const resposta =
        'Abra o link do convite, informe seu nome completo e telefone e '
        'selecione Se juntar ao jogo.';
    expect(find.text(resposta), findsOneWidget);

    final pergunta = find.byKey(
      const ValueKey(
        'pergunta-Recebi um convite para jogar. Como confirmo minha presença?',
      ),
    );
    await tester.ensureVisible(pergunta);
    await tester.tap(pergunta);
    await tester.pumpAndSettle();
    expect(find.text(resposta), findsNothing);

    await tester.tap(pergunta);
    await tester.pumpAndSettle();
    expect(find.text(resposta), findsOneWidget);
  });

  testWidgets('em tela estreita empilha as colunas sem estourar', (
    tester,
  ) async {
    await _abrir(tester, const Size(390, 900));
    expect(tester.takeException(), isNull);
    final forum = tester.getTopLeft(find.byKey(const Key('cartao-forum')));
    final faq = tester.getTopLeft(find.text('Para jogadores'));
    expect(faq.dy, greaterThan(forum.dy));
  });
}

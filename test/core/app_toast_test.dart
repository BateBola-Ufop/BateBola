import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/core/widgets/app_toast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrir(
  WidgetTester tester, {
  Size tela = const Size(1440, 900),
  TipoToast tipo = TipoToast.sucesso,
  String? rotuloAcao,
  VoidCallback? onAcao,
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              key: const Key('mostrar'),
              onPressed: () => mostrarToast(
                context,
                key: const Key('toast'),
                tipo: tipo,
                titulo: 'Encontre quadras perto de você',
                mensagem: 'Digite sua cidade ou estado.',
                rotuloAcao: rotuloAcao,
                onAcao: onAcao,
              ),
              child: const Text('Mostrar'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('mostrar')));
}

double _opacidade(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.byKey(const Key('toast')),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('aparece esmaecendo no canto de cima, à direita', (tester) async {
    await _abrir(tester);
    await tester.pump();
    expect(_opacidade(tester), lessThan(0.1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_opacidade(tester), 1);

    final caixa = tester.getRect(find.byKey(const Key('toast')));
    expect(caixa.right, closeTo(1440 - 24, 1));
    expect(caixa.top, greaterThan(72));
    expect(caixa.width, lessThanOrEqualTo(424));
    expect(find.text('Encontre quadras perto de você'), findsOneWidget);
    expect(find.text('Digite sua cidade ou estado.'), findsOneWidget);
    expect(find.byKey(const ValueKey('toast-sucesso')), findsOneWidget);
  });

  testWidgets('o X faz o toast sumir esmaecendo', (tester) async {
    await _abrir(tester, tipo: TipoToast.info);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('toast-info')), findsOneWidget);

    await tester.tap(find.byKey(const Key('fechar-toast')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacidade(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testWidgets('some sozinho depois de alguns segundos', (tester) async {
    await _abrir(tester, tipo: TipoToast.erro);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('toast')), findsOneWidget);

    await tester.pump(duracaoToast);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testWidgets('um toast novo substitui o anterior', (tester) async {
    await _abrir(tester, tipo: TipoToast.aviso);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mostrar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('toast')), findsOneWidget);
  });

  testWidgets('o botão de texto chama a ação e fecha o toast', (tester) async {
    var chamou = false;
    await _abrir(tester, rotuloAcao: 'Desfazer', onAcao: () => chamou = true);
    await tester.pumpAndSettle();

    // No desktop, o botão fica ao lado do texto.
    expect(
      tester.getCenter(find.text('Desfazer')).dy,
      closeTo(tester.getCenter(find.byKey(const Key('toast'))).dy, 4),
    );
    await tester.tap(find.byKey(const Key('toast-acao')));
    await tester.pumpAndSettle();
    expect(chamou, isTrue);
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testWidgets('no celular ocupa a largura e põe o botão embaixo do texto', (
    tester,
  ) async {
    await _abrir(tester, tela: const Size(320, 700), rotuloAcao: 'Desfazer');
    await tester.pumpAndSettle();

    final caixa = tester.getRect(find.byKey(const Key('toast')));
    expect(caixa.left, closeTo(16, 1));
    expect(caixa.right, closeTo(320 - 16, 1));
    expect(
      tester.getTopLeft(find.text('Desfazer')).dy,
      greaterThan(
        tester.getBottomLeft(find.text('Digite sua cidade ou estado.')).dy,
      ),
    );
  });
}

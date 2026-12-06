import 'package:batebola/app/app.dart';
import 'package:batebola/core/theme/app_colors.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/busca_do_topo.dart';

final _buscaTopo = find.byKey(const Key('busca-topo'));

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

void _ir(WidgetTester tester, String caminho) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo')))).go(caminho);

ScrollPosition _posicao(WidgetTester tester) =>
    tester.state<ScrollableState>(rolagemDaPagina()).position;

Color? _fundoDoTopo(WidgetTester tester) =>
    tester.widget<AppBar>(find.byType(AppBar)).backgroundColor;

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
  });
  tearDown(DadosSimulados.reiniciar);

  testWidgets('na home, a busca do topo some enquanto os filtros aparecem', (
    tester,
  ) async {
    await _abrirApp(tester);
    expect(find.byKey(const Key('buscar')), findsOneWidget);
    expect(_buscaTopo, findsNothing);

    // Um pouco de rolagem: a ilustração sai, mas os filtros continuam.
    _posicao(tester).jumpTo(120);
    await tester.pumpAndSettle();
    expect(_buscaTopo, findsNothing);

    // Filtros totalmente fora de vista: a busca aparece.
    await rolarAteABuscaDoTopo(tester);
    final filtros = tester.getRect(find.byKey(const Key('buscar')));
    expect(filtros.bottom, lessThanOrEqualTo(72));

    // Voltando para cima, ela some de novo.
    _posicao(tester).jumpTo(0);
    await tester.pumpAndSettle();
    expect(_buscaTopo, findsNothing);
  });

  testWidgets('em tela sem filtros, a busca aparece desde a abertura', (
    tester,
  ) async {
    await _abrirApp(tester);
    _ir(tester, '/fale-conosco');
    await tester.pumpAndSettle();
    expect(_buscaTopo, findsOneWidget);
  });

  testWidgets('sobre a seção azul-escura, o topo fica azul-escuro', (
    tester,
  ) async {
    await _abrirApp(tester);
    expect(_fundoDoTopo(tester), isNot(AppColors.navy));

    final posicao = _posicao(tester);
    posicao.jumpTo(posicao.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(_fundoDoTopo(tester), AppColors.navy);
    // A busca e os botões continuam lá.
    expect(_buscaTopo, findsOneWidget);
    expect(find.byKey(const Key('entrar-topo')), findsOneWidget);

    posicao.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_fundoDoTopo(tester), isNot(AppColors.navy));
  });

  testWidgets('o filtro por nome diz "Buscar por nome" na home, na busca e '
      'no modal', (tester) async {
    await _abrirApp(tester);
    expect(find.text('Buscar por nome'), findsOneWidget);
    expect(find.text('Buscar estabelecimento por nome...'), findsNothing);

    _ir(tester, '/busca?busca=Quadra');
    await tester.pumpAndSettle();
    expect(find.text('Buscar por nome'), findsOneWidget);

    _ir(tester, '/fale-conosco');
    await tester.pumpAndSettle();
    await tester.tap(_buscaTopo);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('modal-busca')),
        matching: find.text('Buscar por nome'),
      ),
      findsOneWidget,
    );
  });
}

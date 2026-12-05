import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 1/12/2026, 9h.
final _agora = DateTime(2026, 12, 1, 9);

Future<void> _abrir(
  WidgetTester tester,
  String endereco, {
  double w = 1440,
}) async {
  tester.view.physicalSize = Size(w, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byKey(const Key('logo')))).go(endereco);
  await tester.pumpAndSettle();
}

Finder _noPainel(Finder finder) =>
    find.descendant(of: find.byKey(const Key('painel')), matching: finder);

FilledButton _botaoReservar(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('reservar')));

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('desktop: a lista de quadras continua ao lado do painel', (
    tester,
  ) async {
    await _abrir(tester, '/quadras/1/horarios?data=2026-12-02');

    expect(find.byKey(const Key('painel')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
    expect(_noPainel(find.text('Quadra 1')), findsOneWidget);
    expect(_noPainel(find.text('Dezembro de 2026')), findsOneWidget);
  });

  testWidgets('celular: o painel aparece sozinho, sem a lista', (tester) async {
    await _abrir(tester, '/quadras/1/horarios?data=2026-12-02', w: 400);

    expect(find.byKey(const Key('painel')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsNothing);
  });

  testWidgets('"Reservar quadra" só libera depois de marcar um horário', (
    tester,
  ) async {
    await _abrir(tester, '/quadras/1/horarios?data=2026-12-02');

    expect(_botaoReservar(tester).onPressed, isNull);
    expect(find.text('Escolha um horário'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('hora-10')));
    await tester.pumpAndSettle();

    expect(_botaoReservar(tester).onPressed, isNotNull);
    expect(find.text('Reservar quadra'), findsWidgets);
  });

  testWidgets('o horário da URL (?hora=) já vem marcado', (tester) async {
    await _abrir(tester, '/quadras/1/horarios?data=2026-12-02&hora=10');

    expect(_botaoReservar(tester).onPressed, isNotNull);
  });

  testWidgets('a faixa de dias troca a data e desmarca o horário', (
    tester,
  ) async {
    await _abrir(tester, '/quadras/1/horarios?data=2026-12-02&hora=10');

    await tester.tap(find.byKey(const ValueKey('dia:2026-12-03')));
    await tester.pumpAndSettle();

    expect(_botaoReservar(tester).onPressed, isNull);

    // As setas andam a faixa; o dia escolhido continua o mesmo.
    expect(find.byKey(const ValueKey('dia:2026-12-01')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dias-seguintes')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dia:2026-12-01')), findsNothing);
  });

  testWidgets('fechar o painel volta para a lista', (tester) async {
    await _abrir(tester, '/quadras/1/horarios');

    await tester.tap(find.byKey(const Key('fechar-painel')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('painel')), findsNothing);
    expect(find.text('Reserve uma quadra'), findsOneWidget);
  });

  testWidgets('ao avançar de etapa, a página mostra o topo do painel', (
    tester,
  ) async {
    // Janela baixa: é preciso rolar até "Reservar quadra".
    tester.view.physicalSize = const Size(1440, 734);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/quadras/1/horarios?data=2026-12-02&hora=10');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('reservar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reservar')));
    await tester.pumpAndSettle();

    final topoDoPainel = tester.getTopLeft(find.byKey(const Key('painel'))).dy;
    expect(topoDoPainel, inInclusiveRange(0, 200));
    expect(find.text('Seu horário'), findsOneWidget);
  });
}

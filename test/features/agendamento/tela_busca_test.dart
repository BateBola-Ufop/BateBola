import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/presentation/widgets/quadra_animada_home.dart';
import 'package:batebola/features/agendamento/presentation/widgets/secoes_home.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/busca_do_topo.dart';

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

String _endereco(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

/// Busca pelo modal do topo.
Future<void> _buscarPeloTopo(WidgetTester tester, String texto) async {
  await rolarAteABuscaDoTopo(tester);
  await _tocar(tester, find.byKey(const Key('busca-topo')));
  await tester.enterText(find.byKey(const Key('busca-modal')), texto);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
    Autenticacao.atual = AutenticacaoSimulada();
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('a busca do topo abre a tela de busca, diferente da home', (
    tester,
  ) async {
    await _abrirApp(tester);
    expect(find.byType(QuadraAnimadaHome), findsOneWidget);
    expect(find.byType(SecoesHome), findsOneWidget);

    await _buscarPeloTopo(tester, 'Quadra 3');

    expect(_endereco(tester), '/busca?busca=Quadra+3');
    expect(find.byType(QuadraAnimadaHome), findsNothing);
    expect(find.byType(SecoesHome), findsNothing);
    expect(find.text('Reserve uma quadra'), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsNothing);
    expect(find.byKey(const Key('rodape-versao')), findsOneWidget);
  });

  testWidgets('"Buscar" da home leva à tela de busca com os filtros', (
    tester,
  ) async {
    await _abrirApp(tester);
    await tester.enterText(find.byKey(const Key('busca-local')), 'Ouro Preto');
    await tester.pumpAndSettle();
    // Digitar filtra a home sem trocar de tela.
    expect(_endereco(tester), '/quadras');

    await _tocar(tester, find.byKey(const Key('buscar')));
    expect(_endereco(tester), '/busca?local=Ouro+Preto');
    expect(find.byType(SecoesHome), findsNothing);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsNothing);
  });

  testWidgets('o proprietário busca, vai para a mesma tela de busca e '
      'continua com o menu de proprietário', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/proprietario/quadras');
    await tester.pumpAndSettle();

    await _buscarPeloTopo(tester, 'Quadra 1');

    expect(_endereco(tester), '/busca?busca=Quadra+1');
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.text('Reserve uma quadra'), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(
      find.byKey(const ValueKey('menu:/proprietario/agendamentos')),
      findsOneWidget,
    );
  });

  testWidgets('no celular, a gaveta do proprietário continua a dele nas '
      'telas do cliente', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester, tela: const Size(390, 844));
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/busca?busca=Quadra+1');
    await tester.pumpAndSettle();

    await _tocar(tester, find.byKey(const Key('menu-button')));
    expect(
      find.byKey(const ValueKey('drawer:/proprietario/agendamentos')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('drawer:/perfil')), findsNothing);
  });
}

import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/presentation/widgets/quadra_animada_home.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/busca_do_topo.dart';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

String _endereco(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    // Terça-feira, 9h.
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('a home mostra saudação, filtros e o rodapé com a versão', (
    tester,
  ) async {
    await _abrirApp(tester);

    final saudacao = find.text('Hoje é um ótimo dia para jogar tênis!');
    final titulo = find.text('Reserve uma quadra');
    final quadra = find.image(
      const AssetImage('assets/images/quadra-abertura.png'),
    );
    expect(tester.widget<Text>(saudacao).textAlign, TextAlign.center);
    expect(tester.widget<Text>(titulo).textAlign, TextAlign.center);
    expect(
      tester.getCenter(titulo).dx,
      closeTo(tester.getCenter(quadra).dx, 1),
    );
    final distancia =
        tester.getTopLeft(quadra).dy - tester.getBottomLeft(titulo).dy;
    expect(distancia, inInclusiveRange(0, 2));
    expect(find.byType(QuadraAnimadaHome), findsOneWidget);
    expect(find.byKey(const Key('busca-quadras')), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Amanhã'), findsOneWidget);
    expect(find.text('Qui 03/12'), findsOneWidget);
    expect(find.byKey(const Key('rodape-versao')), findsOneWidget);
  });

  testWidgets('a bola percorre e repete o trajeto da home', (tester) async {
    tester.view.physicalSize = const Size(1440, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Center(child: QuadraAnimadaHome())),
    );
    final bola = find.byKey(const Key('bola-home'));
    final inicio = tester.getTopLeft(bola);
    final quadra = find.byType(QuadraAnimadaHome);
    final tamanhoDaQuadra = tester.getSize(quadra);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 290));
    final anterior = tester.getTopLeft(bola);
    await tester.pump(const Duration(milliseconds: 10));
    final ponto = tester.getTopLeft(bola);
    expect((ponto - inicio).dx, closeTo(222.75, 0.01));
    expect((ponto - inicio).dy, closeTo(-46.25, 0.01));

    await tester.pump(const Duration(milliseconds: 10));
    final seguinte = tester.getTopLeft(bola);
    expect(seguinte.dx, greaterThan(ponto.dx));
    expect(((seguinte - ponto) - (ponto - anterior)).distance, lessThan(2));

    // O primeiro quadro após o fim do ciclo agenda o reinício.
    await tester.pump(const Duration(milliseconds: 2091));
    expect((tester.getTopLeft(bola) - inicio).distance, lessThan(0.01));
    expect(tester.getSize(quadra), tamanhoDaQuadra);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getTopLeft(bola).dx, greaterThan(inicio.dx));
  });

  testWidgets('a bola fica parada com movimento reduzido', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Center(child: QuadraAnimadaHome()),
        ),
      ),
    );
    final bola = find.byKey(const Key('bola-home'));
    final inicio = tester.getTopLeft(bola);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.getTopLeft(bola), inicio);
  });

  testWidgets('"Amanhã" leva a data escolhida para a tela de horários', (
    tester,
  ) async {
    await _abrirApp(tester);

    await tester.tap(find.text('Amanhã'));
    await tester.pumpAndSettle();
    expect(find.text('02/12/2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
    await tester.pumpAndSettle();

    expect(_endereco(tester), '/quadras/1/horarios?data=2026-12-02');
  });

  testWidgets('amanhã filtra quadras pelos horários livres da segunda-feira', (
    tester,
  ) async {
    DadosSimulados.agora = () => DateTime(2026, 12, 6, 9);
    final quadra1 = DadosSimulados.quadraPorId('1')!;
    final quadra3 = DadosSimulados.quadraPorId('3')!;
    DadosSimulados.quadras = [
      quadra1.copiar(
        janelas: [
          const JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 18),
        ],
      ),
      quadra3.copiar(
        janelas: [
          const JanelaFuncionamento(diaSemana: 2, horaInicio: 8, horaFim: 18),
        ],
      ),
    ];

    await _abrirApp(tester);
    await tester.tap(find.text('Amanhã'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
    await tester.pumpAndSettle();
    expect(_endereco(tester), '/quadras/1/horarios?data=2026-12-07');
    expect(find.byKey(const ValueKey('hora-8')), findsOneWidget);
  });

  testWidgets('é possível limpar a data selecionada no filtro', (tester) async {
    await _abrirApp(tester);

    await tester.tap(find.text('Amanhã'));
    await tester.pumpAndSettle();
    expect(find.text('02/12/2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar data'));
    await tester.pumpAndSettle();

    expect(find.text('02/12/2026'), findsNothing);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
  });

  testWidgets('a busca do topo abre o modal e filtra a lista de quadras', (
    tester,
  ) async {
    await _abrirApp(tester);

    await rolarAteABuscaDoTopo(tester);
    await tester.tap(find.byKey(const Key('busca-topo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('modal-busca')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('busca-modal')), 'Quadra 3');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('modal-busca')), findsNothing);
    expect(_endereco(tester), '/busca?busca=Quadra+3');
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsNothing);
  });

  testWidgets('a data escolhida no modal chega à lista e aos horários', (
    tester,
  ) async {
    await _abrirApp(tester);

    await rolarAteABuscaDoTopo(tester);
    await tester.tap(find.byKey(const Key('busca-topo')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('modal-busca')),
        matching: find.text('Amanhã'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('buscar-modal')));
    await tester.pumpAndSettle();

    expect(_endereco(tester), '/busca?data=2026-12-02');
    expect(find.text('02/12/2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
    await tester.pumpAndSettle();
    expect(_endereco(tester), '/quadras/1/horarios?data=2026-12-02');
  });

  testWidgets('a busca por cidade ou estado filtra as quadras', (tester) async {
    // Seed: Quadra 1 em Ouro Preto - MG, Quadra 3 em João Monlevade - MG.
    await _abrirApp(tester);
    expect(find.text('Ouro Preto - MG'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('busca-local')),
      'joao monlevade',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsNothing);

    // A UF sozinha traz as duas; outra cidade não traz nenhuma.
    await tester.enterText(find.byKey(const Key('busca-local')), 'MG');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('busca-local')), 'Mariana');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsNothing);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsNothing);
  });

  testWidgets('a cidade escolhida no modal chega à lista', (tester) async {
    await _abrirApp(tester);

    await rolarAteABuscaDoTopo(tester);
    await tester.tap(find.byKey(const Key('busca-topo')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('local-modal')), 'Ouro Preto');
    await tester.tap(find.byKey(const Key('buscar-modal')));
    await tester.pumpAndSettle();

    expect(_endereco(tester), '/busca?local=Ouro+Preto');
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsNothing);
  });

  testWidgets('"Usar minha localização" pergunta antes e leva ao campo de '
      'cidade', (tester) async {
    await _abrirApp(tester);

    await tester.tap(find.byKey(const Key('usar-localizacao')));
    await tester.pumpAndSettle();
    expect(find.text('Podemos usar sua localização?'), findsOneWidget);

    // "Agora não" só fecha.
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aviso-localizacao')), findsNothing);

    await tester.tap(find.byKey(const Key('usar-localizacao')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Usar minha localização'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aviso-localizacao')), findsOneWidget);
    final campo = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('busca-local')),
        matching: find.byType(TextField),
      ),
    );
    expect(campo.focusNode?.hasFocus, isTrue);
  });

  testWidgets('o calendário abre embaixo do campo de data, sem escurecer a '
      'tela', (tester) async {
    await _abrirApp(tester);

    final campo = find.byKey(const Key('data-quadras'));
    await tester.tap(campo);
    await tester.pumpAndSettle();

    final calendario = find.byKey(const Key('calendario'));
    expect(calendario, findsOneWidget);
    // Logo abaixo do campo, alinhado à esquerda dele.
    expect(
      tester.getTopLeft(calendario).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(campo).dy),
    );
    expect(
      tester.getTopLeft(calendario).dy - tester.getBottomLeft(campo).dy,
      lessThan(16),
    );
    expect(tester.getTopLeft(calendario).dx, tester.getTopLeft(campo).dx);
    // Sem fundo escuro.
    final barreiras = tester.widgetList<ModalBarrier>(
      find.byType(ModalBarrier),
    );
    final cor = barreiras.last.color;
    expect(cor == null || cor.a == 0, isTrue);

    // Hoje é 1/12/2026: dias anteriores não podem ser escolhidos e o mês
    // anterior está desligado.
    expect(find.text('Dezembro de 2026'), findsWidgets);
    expect(
      tester
          .widget<InkWell>(
            find.byKey(const ValueKey('calendario-dia:2026-11-30')),
          )
          .onTap,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('calendario-anterior')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('calendario-dia:2026-12-10')));
    await tester.pumpAndSettle();
    expect(calendario, findsNothing);
    expect(find.text('10/12/2026'), findsOneWidget);
  });

  testWidgets('fechar o modal sem buscar não muda a página', (tester) async {
    await _abrirApp(tester);

    await rolarAteABuscaDoTopo(tester);
    await tester.tap(find.byKey(const Key('busca-topo')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 1100));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('modal-busca')), findsNothing);
    expect(_endereco(tester), '/quadras');
  });

  testWidgets('data fora do período na URL é ignorada', (tester) async {
    await _abrirApp(tester);

    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .go('/quadras/1/horarios?data=2020-01-01');
    await tester.pumpAndSettle();

    expect(find.text('01/01/2020'), findsNothing);
  });
}

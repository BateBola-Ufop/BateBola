import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 1/12/2026, 9h. A Quadra 1 tem 10h livre na quarta, 2/12.
final _agora = DateTime(2026, 12, 1, 9);

String _endereco(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

Future<void> _tocar(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Abre o horário 10h de 2/12 da Quadra 1 e preenche o responsável.
Future<void> _irAoResumo(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byKey(const Key('logo'))))
      .go('/quadras/1/horarios?data=2026-12-02&hora=10');
  await tester.pumpAndSettle();
  await _tocar(tester, const Key('reservar'));

  expect(
    find.text('Quarta-feira, 2 de dezembro · 10h–11h · Quadra 1'),
    findsOneWidget,
  );
  await tester.enterText(find.byType(TextFormField).at(0), 'Marina Costa');
  await tester.enterText(find.byType(TextFormField).at(1), '31900001200');
  await _tocar(tester, const Key('revisar'));
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('o resumo mostra o horário e o responsável', (tester) async {
    await _irAoResumo(tester);

    expect(find.text('Resumo da reserva'), findsOneWidget);
    expect(find.text('Quarta-feira, 2 de dezembro · 10h–11h'), findsOneWidget);
    expect(find.text('Marina Costa · (31) 90000-1200'), findsOneWidget);
  });

  testWidgets('"Editar responsável" volta ao formulário com os dados', (
    tester,
  ) async {
    await _irAoResumo(tester);
    await _tocar(tester, const Key('editar-responsavel'));

    expect(find.text('Seu horário'), findsOneWidget);
    expect(find.text('Marina Costa'), findsOneWidget);
  });

  testWidgets('"Editar horário" volta ao painel com o horário marcado', (
    tester,
  ) async {
    await _irAoResumo(tester);
    await _tocar(tester, const Key('editar-horario'));

    expect(_endereco(tester), '/quadras/1/horarios?data=2026-12-02&hora=10');
    final reservar = tester.widget<FilledButton>(
      find.byKey(const Key('reservar')),
    );
    expect(reservar.onPressed, isNotNull);
  });

  testWidgets('horário ocupado nesse meio-tempo: aviso e escolher outro', (
    tester,
  ) async {
    await _irAoResumo(tester);

    // Outra pessoa reserva o mesmo horário antes de concluir.
    await DadosSimulados.agendar(
      horario: HorarioEscolhido(
        quadra: DadosSimulados.quadraPorId('1')!,
        data: DateTime(2026, 12, 2),
        hora: 10,
      ),
      nome: 'Outra Pessoa',
      telefone: '31988887777',
    );
    await _tocar(tester, const Key('concluir'));

    expect(find.byKey(const Key('alerta')), findsOneWidget);
    expect(find.text('Horário indisponível'), findsOneWidget);

    await _tocar(tester, const Key('alerta-principal'));

    expect(_endereco(tester), '/quadras/1/horarios?data=2026-12-02');
    expect(find.byKey(const ValueKey('hora-10')), findsNothing);
  });

  testWidgets('confirmada: mostra o responsável e o convite para copiar', (
    tester,
  ) async {
    await _irAoResumo(tester);
    await _tocar(tester, const Key('concluir'));

    expect(find.text('Reserva confirmada!'), findsOneWidget);
    expect(find.text('Marina Costa · (31) 90000-1200'), findsOneWidget);
    expect(find.byKey(const Key('google-agenda')), findsOneWidget);

    await _tocar(tester, const Key('convidar'));

    expect(find.byKey(const Key('modal-sheet')), findsOneWidget);
    final convite = tester.widget<SelectableText>(
      find.byKey(const Key('texto-convite')),
    );
    expect(
      convite.data,
      contains('Quadra 1 no BateBola: Quarta-feira, 2 de dezembro · 10h–11h'),
    );

    // A área de transferência é do sistema: no teste, só confirma a chamada.
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (chamada) async {
        if (chamada.method == 'Clipboard.setData') {
          copiado = (chamada.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _tocar(tester, const Key('modal-principal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(copiado, convite.data);

    expect(find.byKey(const Key('modal-sheet')), findsNothing);
    expect(find.text('Convite copiado'), findsOneWidget);
  });
}

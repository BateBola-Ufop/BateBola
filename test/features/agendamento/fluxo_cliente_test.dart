import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 9h: sobram horários livres hoje e nos dias seguintes.
final _agora = DateTime(2026, 12, 1, 9);

Finder _botoesDeHora() => find.byWidgetPredicate((widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('hora-');
});

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _escolherPrimeiroHorario(
  WidgetTester tester,
  String quadraId,
) async {
  await tester.tap(find.byKey(ValueKey('ver-horarios-$quadraId')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(_botoesDeHora().first);
  await tester.tap(_botoesDeHora().first);
  await tester.pumpAndSettle();
  await _reservar(tester);
}

/// "Revisar reserva" e, no resumo, "Concluir reserva".
Future<void> _revisarEConcluir(WidgetTester tester) async {
  await _tocar(tester, const Key('revisar'));
  await _tocar(tester, const Key('concluir'));
}

Future<void> _tocar(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Toca em "Reservar quadra", no fim do painel de horários.
Future<void> _reservar(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('reservar')));
  await tester.tap(find.byKey(const Key('reservar')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('lista só as quadras ativas', (tester) async {
    await _abrirApp(tester);

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Quadra 3'), findsOneWidget);
    expect(find.text('Quadra 4'), findsNothing);
  });

  testWidgets('fluxo completo: quadra, horário, dados e confirmação', (
    tester,
  ) async {
    await _abrirApp(tester);

    await _escolherPrimeiroHorario(tester, '1');
    expect(find.text('Adicionar responsável'), findsWidgets);
    expect(find.text('Seu horário'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Maria da Silva');
    await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
    await _revisarEConcluir(tester);

    expect(find.text('Reserva confirmada!'), findsOneWidget);
    expect(find.textContaining('Maria da Silva'), findsOneWidget);
    expect(find.byKey(const Key('google-agenda')), findsOneWidget);
  });

  testWidgets(
    'CT02: reserva confirmada mostra quadra, data e horário, e o horário '
    'deixa de aparecer como livre',
    (tester) async {
      // Cenário da issue: 10:00 da Quadra 1 em 20/11/2026 (sexta-feira).
      DadosSimulados.agora = () => DateTime(2026, 11, 20, 8);

      await _abrirApp(tester);

      await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('hora-10')));
      await tester.tap(find.byKey(const ValueKey('hora-10')));
      await tester.pumpAndSettle();
      await _reservar(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Maria da Silva',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
      await _revisarEConcluir(tester);

      expect(find.text('Reserva confirmada!'), findsOneWidget);
      final painel = find.byKey(const Key('painel'));
      expect(
        find.descendant(of: painel, matching: find.text('Quadra 1')),
        findsOneWidget,
      );
      expect(
        find.text('Sexta-feira, 20 de novembro · 10h–11h'),
        findsOneWidget,
      );

      // O horário ocupado some da lista para outro cliente.
      await tester.ensureVisible(find.byKey(const Key('voltar-quadras')));
      await tester.tap(find.byKey(const Key('voltar-quadras')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ver-horarios-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('hora-10')), findsNothing);
    },
  );

  testWidgets('recusa a reserva sem nome e sem telefone', (tester) async {
    await _abrirApp(tester);

    await _escolherPrimeiroHorario(tester, '3');
    await _tocar(tester, const Key('revisar'));

    expect(find.text('Informe seu nome completo'), findsOneWidget);
    expect(find.text('Informe o telefone'), findsOneWidget);
    expect(find.text('Reserva confirmada!'), findsNothing);
  });

  testWidgets('mostra "Limite diário atingido" no terceiro horário do dia', (
    tester,
  ) async {
    final quadra = DadosSimulados.quadraPorId('1')!;
    final dia = DadosSimulados.primeiroDiaComHorarios(
      quadra,
      DadosSimulados.hoje(),
    );
    final livres = DadosSimulados.horariosLivres(quadra, dia);

    // O mesmo telefone já tem 2 horários nesse dia.
    for (final hora in livres.take(2)) {
      await DadosSimulados.agendar(
        horario: HorarioEscolhido(quadra: quadra, data: dia, hora: hora),
        nome: 'Carlos Eduardo Dias',
        telefone: '31999990000',
      );
    }

    await _abrirApp(tester);
    await _escolherPrimeiroHorario(tester, '1');
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Carlos Eduardo Dias',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '31999990000');
    await _revisarEConcluir(tester);

    expect(find.text('Limite diário atingido'), findsOneWidget);
    expect(find.text('Escolher outra data'), findsOneWidget);
    expect(find.text('Reserva confirmada!'), findsNothing);
  });
}

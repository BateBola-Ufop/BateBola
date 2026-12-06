import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 1/12/2026, 9h. A Quadra 1 tem 10h livre na quarta, 2/12.
final _agora = DateTime(2026, 12, 1, 9);

const _toggle = Key('usar-meus-dados');

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

String _texto(WidgetTester tester, int indice) => tester
    .widget<TextFormField>(find.byType(TextFormField).at(indice))
    .controller!
    .text;

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _entrarComoJogador(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('entrar-topo')));
  await tester.pumpAndSettle();
  await tester.enterText(_campo('entrada-jogador-nome'), 'Maria da Silva');
  await tester.enterText(_campo('entrada-jogador-telefone'), '31988887777');
  await tester.tap(find.byKey(const Key('confirmar-entrada-jogador')));
  await tester.pumpAndSettle();
}

/// Abre o formulário "Adicionar responsável" do horário 10h de 2/12.
Future<void> _abrirFormulario(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byKey(const Key('logo'))))
      .go('/quadras/1/horarios?data=2026-12-02&hora=10');
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('reservar')));
  await tester.tap(find.byKey(const Key('reservar')));
  await tester.pumpAndSettle();
}

Future<void> _tocarToggle(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(_toggle));
  await tester.tap(find.byKey(_toggle));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  Future<void> continuar(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('revisar')));
    await tester.tap(find.byKey(const Key('revisar')));
    await tester.pumpAndSettle();
  }

  testWidgets('CA4: sem login, o toggle fica oculto e o preenchimento manual '
      'segue para a revisão', (tester) async {
    await _abrirApp(tester);
    await _abrirFormulario(tester);

    expect(find.text('Adicionar responsável'), findsWidgets);
    expect(find.byKey(_toggle), findsNothing);
    expect(find.text('Usar meus dados como responsável'), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), 'João Pereira');
    await tester.enterText(find.byType(TextFormField).at(1), '31977776666');
    expect(find.text('Continuar'), findsOneWidget);
    await continuar(tester);
    expect(find.text('Resumo da reserva'), findsOneWidget);
    expect(find.text('João Pereira · (31) 97777-6666'), findsOneWidget);
  });

  testWidgets('CA1: logado, o toggle começa desligado e, ligado, preenche os '
      'dois campos com os dados da conta', (tester) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirFormulario(tester);

    expect(find.text('Usar meus dados como responsável'), findsOneWidget);
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isFalse);
    expect(_texto(tester, 0), '');
    expect(_texto(tester, 1), '');

    await _tocarToggle(tester);
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isTrue);
    expect(_texto(tester, 0), 'Maria da Silva');
    expect(_texto(tester, 1), '(31) 98888-7777');
    // Ainda é preciso tocar em "Continuar" para revisar.
    expect(find.text('Resumo da reserva'), findsNothing);
  });

  testWidgets('desligar o toggle mantém os valores para ajuste manual', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirFormulario(tester);

    await _tocarToggle(tester);
    await _tocarToggle(tester);
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isFalse);
    expect(_texto(tester, 0), 'Maria da Silva');
    expect(_texto(tester, 1), '(31) 98888-7777');

    await tester.enterText(find.byType(TextFormField).at(0), 'Maria Souza');
    await tester.pump();
    expect(_texto(tester, 0), 'Maria Souza');
  });

  testWidgets('editar um campo preenchido desliga o toggle', (tester) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirFormulario(tester);

    await _tocarToggle(tester);
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isTrue);

    await tester.enterText(find.byType(TextFormField).at(0), 'Maria Souza');
    await tester.pump();
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isFalse);
    expect(_texto(tester, 0), 'Maria Souza');
  });

  testWidgets('CA2: a revisão mostra os dados que o toggle preencheu', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirFormulario(tester);

    await _tocarToggle(tester);
    await continuar(tester);

    expect(find.text('Resumo da reserva'), findsOneWidget);
    expect(find.text('Maria da Silva · (31) 98888-7777'), findsOneWidget);
  });

  testWidgets('CA3: logado, com o toggle desligado, dá para pôr outra pessoa '
      'como responsável', (tester) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirFormulario(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Outra Pessoa');
    await tester.enterText(find.byType(TextFormField).at(1), '31966665555');
    expect(tester.widget<Switch>(find.byKey(_toggle)).value, isFalse);
    await continuar(tester);

    expect(find.text('Outra Pessoa · (31) 96666-5555'), findsOneWidget);
    expect(find.text('Maria da Silva · (31) 98888-7777'), findsNothing);
  });
}

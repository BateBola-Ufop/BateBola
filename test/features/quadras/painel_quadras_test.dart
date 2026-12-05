import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

// Os testes do painel já começam com o proprietário logado.
Future<void> _irPara(WidgetTester tester, String caminho) async {
  final context = tester.element(find.byKey(const Key('logo')));
  GoRouter.of(context).go(caminho);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('T20: painel lista todas as quadras, com nome e situação', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Quadra 3'), findsOneWidget);
    expect(find.text('Quadra 4'), findsOneWidget);
    expect(find.text('Ativa'), findsNWidgets(2));
    expect(find.text('Inativa'), findsOneWidget);
  });

  testWidgets('T21: recusa cadastrar quadra sem nome', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o nome da quadra'), findsOneWidget);
  });

  testWidgets('T21: recusa cadastrar quadra com nome repetido', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).first, ' quadra 1 ');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Já existe uma quadra com esse nome'), findsOneWidget);
    expect(DadosSimulados.todasQuadras(), hasLength(3));
  });

  testWidgets('T21: editar sem trocar o nome não acusa nome repetido', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Já existe uma quadra com esse nome'), findsNothing);
  });

  testWidgets('T21: editar quadra muda a descrição que o cliente vê', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Nova descrição da Quadra 1',
    );
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    await _irPara(tester, '/quadras');
    expect(find.text('Nova descrição da Quadra 1'), findsOneWidget);
  });

  testWidgets('T22: desativar quadra some para o cliente mas fica no painel', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    expect(find.text('Quadra 1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('alterar-situacao-quadra-1')));
    await tester.pumpAndSettle();

    // Continua no painel, agora marcada como inativa.
    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Inativa'), findsNWidgets(2));

    // Some da lista do cliente.
    await _irPara(tester, '/quadras');
    expect(find.text('Quadra 1'), findsNothing);

    // Reativar devolve a quadra para o cliente.
    await _irPara(tester, '/proprietario/quadras');
    await tester.tap(find.byKey(const ValueKey('alterar-situacao-quadra-1')));
    await tester.pumpAndSettle();

    await _irPara(tester, '/quadras');
    expect(find.text('Quadra 1'), findsOneWidget);
  });

  testWidgets('remover quadra pede confirmação e preserva agendamentos', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    await tester.tap(find.byKey(const ValueKey('remover-quadra-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('agendamentos futuros'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Quadra 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remover-quadra-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirmar-remocao-quadra')));
    await tester.pumpAndSettle();

    expect(find.text('Quadra 1'), findsNothing);
    expect(
      DadosSimulados.todasAsReservas().any(
        (reserva) => reserva.horario.quadra.id == '1',
      ),
      isTrue,
    );
  });

  testWidgets(
    'CT07: quadra cadastrada com horários aparece para o cliente e só os '
    'horários dentro do período podem ser reservados',
    (tester) async {
      // Data fixa antes da segunda usada abaixo, para os horários não
      // contarem como já passados.
      DadosSimulados.agora = () => DateTime(2026, 11, 22, 7);

      await _abrirApp(tester);
      await _irPara(tester, '/proprietario/quadras/nova');

      await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Piso sintético',
      );

      // Liga segunda a sexta (dias 1 a 5); domingo e sábado ficam fechados.
      // O padrão ao ligar um dia é 08:00 às 18:00.
      for (var dia = 1; dia <= 5; dia++) {
        await tester.tap(find.byKey(ValueKey('dia-$dia')));
        await tester.pump();
      }

      await tester.ensureVisible(find.text('Salvar'));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      // Volta ao painel e a quadra nova já aparece.
      expect(find.text('Quadra Nova'), findsOneWidget);

      final quadra = DadosSimulados.todasQuadras().firstWhere(
        (q) => q.nome == 'Quadra Nova',
      );
      expect(quadra.ativa, isTrue);

      await _irPara(tester, '/quadras');
      expect(find.text('Quadra Nova'), findsOneWidget);

      // Segunda-feira (23/11/2026): dentro do período, 10h está livre e
      // 19h não é nem oferecido (fora do período).
      final segunda = DateTime(2026, 11, 23);
      final livresSegunda = DadosSimulados.horariosLivres(quadra, segunda);
      expect(livresSegunda, contains(10));
      expect(livresSegunda, isNot(contains(19)));

      // Domingo (22/11/2026): sem janela cadastrada, não sobra horário.
      final domingo = DateTime(2026, 11, 22);
      expect(DadosSimulados.horariosLivres(quadra, domingo), isEmpty);
    },
  );
}

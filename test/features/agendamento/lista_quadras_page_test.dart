import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/presentation/pages/lista_quadras_page.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _pagina() => MaterialApp(
  theme: AppTheme.light,
  home: const Scaffold(body: ListaQuadrasPage()),
);

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('cenário 1: mostra as quadras ativas e não mostra a desativada', (
    tester,
  ) async {
    DadosSimulados.quadras = [
      const Quadra(id: '1', nome: 'Quadra 1', descricao: 'Saibro, coberta'),
      const Quadra(id: '2', nome: 'Quadra 2', descricao: 'Piso rápido'),
      const Quadra(
        id: '3',
        nome: 'Quadra 3',
        descricao: 'Em manutenção',
        ativa: false,
      ),
    ];

    await tester.pumpWidget(_pagina());
    await tester.pumpAndSettle();

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Saibro, coberta'), findsOneWidget);
    expect(find.text('Quadra 2'), findsOneWidget);
    expect(find.text('Piso rápido'), findsOneWidget);
    expect(find.text('Quadra 3'), findsNothing);
    expect(find.text('Em manutenção'), findsNothing);
  });

  testWidgets('cenário 2: sem quadra ativa, mostra a mensagem', (tester) async {
    DadosSimulados.quadras = [
      const Quadra(
        id: '3',
        nome: 'Quadra 3',
        descricao: 'Em manutenção',
        ativa: false,
      ),
    ];

    await tester.pumpWidget(_pagina());
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma quadra disponível no momento'), findsOneWidget);
    expect(find.text('Ver horários'), findsNothing);
  });

  testWidgets('com os dados do seed: Quadra 1 e Quadra 3, sem a Quadra 4', (
    tester,
  ) async {
    await tester.pumpWidget(_pagina());
    await tester.pumpAndSettle();

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Quadra 3'), findsOneWidget);
    expect(find.text('Quadra 4'), findsNothing);
  });

  testWidgets('mostra "Carregando quadras..." enquanto busca', (tester) async {
    DadosSimulados.atraso = const Duration(milliseconds: 50);

    await tester.pumpWidget(_pagina());
    expect(find.text('Carregando quadras...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Carregando quadras...'), findsNothing);
    expect(find.text('Quadra 1'), findsOneWidget);
  });

  testWidgets('mostra o erro e permite tentar de novo', (tester) async {
    DadosSimulados.simularFalha = true;

    await tester.pumpWidget(_pagina());
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar as quadras.'), findsOneWidget);
    expect(find.text('Quadra 1'), findsNothing);

    DadosSimulados.simularFalha = false;
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Quadra 1'), findsOneWidget);
  });
}

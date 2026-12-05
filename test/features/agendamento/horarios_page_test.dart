import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/presentation/pages/horarios_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 1/12/2026, 9h. O sábado do seed é 12/12 (9h da Quadra 1 ocupada).
final _agora = DateTime(2026, 12, 1, 9);
final _sabadoDoSeed = DateTime(2026, 12, 12);
final _domingo = DateTime(2026, 12, 6);

Widget _pagina({required DateTime data}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: SingleChildScrollView(
      child: HorariosPage(quadraId: '1', dataInicial: data),
    ),
  ),
);

Finder _hora(int hora) => find.byKey(ValueKey('hora-$hora'));

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  testWidgets('CT01: mostra 8h, 10h e 11h e não mostra a 9h', (tester) async {
    await tester.pumpWidget(_pagina(data: _sabadoDoSeed));
    await tester.pumpAndSettle();

    expect(_hora(8), findsOneWidget);
    expect(_hora(10), findsOneWidget);
    expect(_hora(11), findsOneWidget);
    expect(_hora(9), findsNothing);
  });

  testWidgets('domingo: informa que não há horários nessa data', (
    tester,
  ) async {
    await tester.pumpWidget(_pagina(data: _domingo));
    await tester.pumpAndSettle();

    expect(
      find.text('Não há horários livres nesta data. Escolha outra data.'),
      findsOneWidget,
    );
    expect(_hora(8), findsNothing);
  });

  testWidgets('mostra "Carregando horários..." enquanto busca', (tester) async {
    DadosSimulados.atraso = const Duration(milliseconds: 50);

    await tester.pumpWidget(_pagina(data: _sabadoDoSeed));
    expect(find.text('Carregando horários...'), findsOneWidget);

    // Primeiro carrega a quadra, depois os horários da data.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Carregando horários...'), findsNothing);
    expect(_hora(8), findsOneWidget);
  });

  testWidgets('mostra o erro e permite tentar de novo', (tester) async {
    DadosSimulados.simularFalha = true;

    await tester.pumpWidget(_pagina(data: _sabadoDoSeed));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar os horários.'), findsOneWidget);
    expect(_hora(8), findsNothing);

    DadosSimulados.simularFalha = false;
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(_hora(8), findsOneWidget);
  });
}

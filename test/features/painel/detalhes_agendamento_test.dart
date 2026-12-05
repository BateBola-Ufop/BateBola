import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/painel/data/agendamentos_proprietario.dart';
import 'package:batebola/features/painel/presentation/pages/detalhes_agendamento_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

// Seed: 07/12/2026 (segunda), Quadra 1 às 9h, Maria Souza Lima.
const _idDoSeed = 'seed-7-1-9';

Widget _app(Widget pagina) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: SingleChildScrollView(child: pagina)),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  });

  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
    DadosSimulados.atraso = Duration.zero;
    AgendamentosProprietario.atual = const AgendamentosSimulados();
  });
  tearDown(DadosSimulados.reiniciar);

  testWidgets('mostra quadra, data, horário e contato do cliente', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const DetalhesAgendamentoPage(reservaId: _idDoSeed)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detalhes do agendamento'), findsOneWidget);
    expect(find.textContaining('Quadra 1'), findsOneWidget);
    expect(find.textContaining('7 de dezembro de 2026'), findsOneWidget);
    expect(find.text('09h às 10h · 1 hora'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
    expect(find.textContaining('Maria Souza Lima'), findsOneWidget);
    expect(find.textContaining('(31) 99999-0001'), findsOneWidget);
    expect(find.byKey(const Key('whatsapp')), findsOneWidget);
  });

  testWidgets('avisa quando o agendamento não existe', (tester) async {
    await tester.pumpWidget(
      _app(const DetalhesAgendamentoPage(reservaId: 'nao-existe')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agendamento não encontrado.'), findsOneWidget);
  });
}

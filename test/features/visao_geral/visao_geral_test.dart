import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/painel/data/agendamentos_proprietario.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:batebola/features/visao_geral/domain/resumo_locacoes.dart';
import 'package:batebola/features/visao_geral/presentation/pages/visao_geral_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

// Seed (com "agora" em 1/12/2026): 07/12 (seg) Quadra 1 às 9h e 10h;
// 08/12 (ter) Quadra 1 às 10h e 11h; 09/12 (qua) Quadra 3 às 14h;
// 12/12 (sáb) Quadra 1 às 9h; 21/12 (seg) Quadra 3 às 15h.
final _agora = DateTime(2026, 12, 1, 9);

Reserva _reserva(String quadra, DateTime data, int hora, String tel) => Reserva(
  id: '$quadra-$data-$hora',
  horario: HorarioEscolhido(
    quadra: Quadra(id: quadra, nome: quadra, descricao: ''),
    data: data,
    hora: hora,
  ),
  nomeCliente: 'Cliente',
  telefone: tel,
);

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
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
    AgendamentosProprietario.atual = const AgendamentosSimulados();
  });
  tearDown(DadosSimulados.reiniciar);

  group('Resumo das locações', () {
    test('conta locações, clientes, hora e quadra mais procuradas', () {
      final resumo = ResumoLocacoes([
        _reserva('Quadra 3', DateTime(2026, 12, 7), 9, '1'),
        _reserva('Quadra 1', DateTime(2026, 12, 7), 10, '1'),
        _reserva('Quadra 1', DateTime(2026, 12, 8), 9, '2'),
      ]);

      expect(resumo.total, 3);
      expect(resumo.clientes, 2);
      expect(resumo.horaMaisProcurada, 9);
      expect(resumo.quadraMaisReservada, 'Quadra 1');
      expect(resumo.porDiaDaSemana, {1: 2, 2: 1});
    });

    test('no empate, fica a hora mais cedo e a quadra em ordem alfabética', () {
      final resumo = ResumoLocacoes([
        _reserva('Quadra B', DateTime(2026, 12, 7), 15, '1'),
        _reserva('Quadra A', DateTime(2026, 12, 7), 8, '2'),
      ]);

      expect(resumo.horaMaisProcurada, 8);
      expect(resumo.quadraMaisReservada, 'Quadra A');
    });

    test('sem locações, não há hora nem quadra em destaque', () {
      final resumo = ResumoLocacoes(const []);

      expect(resumo.total, 0);
      expect(resumo.horaMaisProcurada, isNull);
      expect(resumo.quadraMaisReservada, isNull);
    });
  });

  test('horas disponíveis no ano somam as janelas das quadras ativas', () {
    const quadras = [
      Quadra(
        id: 'a',
        nome: 'A',
        descricao: '',
        janelas: [
          JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 10),
        ],
      ),
      Quadra(
        id: 'b',
        nome: 'B',
        descricao: '',
        ativa: false,
        janelas: [
          JanelaFuncionamento(diaSemana: 1, horaInicio: 8, horaFim: 18),
        ],
      ),
    ];
    // 2027 tem 52 segundas-feiras; só a quadra ativa conta (2 h cada).
    expect(horasDisponiveisNoAno(quadras, 2027), 104);
  });

  Future<void> abrir(WidgetTester tester, int ano) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(VisaoGeralPage(anoInicial: ano)));
    await tester.pumpAndSettle();
  }

  String valor(WidgetTester tester, String chave) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(Key(chave)),
          matching: find.byType(Text),
        ),
      )
      .elementAt(1)
      .data!;

  testWidgets('visão geral mostra os números e as reservas por mês do ano', (
    tester,
  ) async {
    await abrir(tester, 2026);

    expect(valor(tester, 'numero-reservas'), '7');
    expect(valor(tester, 'numero-horas'), '7 h');
    expect(valor(tester, 'numero-quadras'), '2');
    expect(find.text('Reservas por mês'), findsOneWidget);
    // Todas as reservas do seed são de dezembro.
    expect(
      tester.getSize(find.byKey(const ValueKey('barra-mes-12'))).height,
      greaterThan(0),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('barra-mes-11'))).height,
      0,
    );
  });

  testWidgets('ano sem reservas mostra zero', (tester) async {
    await abrir(tester, 2025);

    expect(valor(tester, 'numero-reservas'), '0');
    expect(
      tester.getSize(find.byKey(const ValueKey('barra-mes-12'))).height,
      0,
    );
  });
}

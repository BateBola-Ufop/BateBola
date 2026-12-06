import 'package:batebola/core/theme/app_theme.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/painel/data/agendamentos_proprietario.dart';
import 'package:batebola/features/painel/presentation/pages/agendamentos_page.dart';
import 'package:batebola/features/relatorios/presentation/pages/relatorio_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 1/12/2026. O seed começa na segunda 30/11:
// 07/12 Quadra 1 às 9h e 10h; 08/12 Quadra 1 às 10h e 11h; 09/12 Quadra 3 às
// 14h; 12/12 Quadra 1 às 9h; 21/12 Quadra 3 às 15h.
final _agora = DateTime(2026, 12, 1, 9);

Widget _app(Widget pagina) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: SingleChildScrollView(child: pagina)),
);

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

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

  group('T31: agendamentos com filtros', () {
    testWidgets(
      'mostra os agendamentos da data, com horário, nome e telefone',
      (tester) async {
        _telaGrande(tester);
        await tester.pumpWidget(
          _app(AgendamentosPage(dataInicial: DateTime(2026, 12, 7))),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('2 reservas encontradas · 7 de dezembro de 2026'),
          findsOneWidget,
        );
        expect(find.text('Maria Souza Lima'), findsOneWidget);
        expect(find.text('João Pereira Alves'), findsOneWidget);
        expect(find.text('09h–10h'), findsOneWidget);
        expect(find.text('Ana Clara Rocha'), findsNothing);
        expect(find.text('Ver detalhes'), findsNWidgets(2));
      },
    );

    testWidgets('filtra pela quadra (HU09)', (tester) async {
      _telaGrande(tester);
      // Uma reserva na Quadra 3 no mesmo dia das reservas da Quadra 1.
      await DadosSimulados.agendar(
        horario: HorarioEscolhido(
          quadra: DadosSimulados.quadraPorId('3')!,
          data: DateTime(2026, 12, 7),
          hora: 8,
        ),
        nome: 'Paula Teixeira',
        telefone: '31988887777',
      );

      await tester.pumpWidget(
        _app(AgendamentosPage(dataInicial: DateTime(2026, 12, 7))),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('3 reservas encontradas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('seletor-campo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('seletor-opcao:Quadra 1')));
      await tester.pumpAndSettle();

      // O filtro só vale depois de "Aplicar filtros".
      expect(find.textContaining('3 reservas encontradas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('aplicar-filtros')));
      await tester.pumpAndSettle();

      expect(find.textContaining('2 reservas encontradas'), findsOneWidget);
      expect(find.text('Maria Souza Lima'), findsOneWidget);
      expect(find.text('Paula Teixeira'), findsNothing);
    });

    group('seletor de quadra pesquisável', () {
      String valorDoCampo(WidgetTester tester) =>
          tester.widget<Text>(find.byKey(const Key('seletor-valor'))).data!;
      Finder opcao(String nome) => find.byKey(ValueKey('seletor-opcao:$nome'));
      bool marcada(WidgetTester tester, String nome) => tester
          .widget<Semantics>(
            find
                .ancestor(of: opcao(nome), matching: find.byType(Semantics))
                .first,
          )
          .properties
          .selected!;

      Future<void> abrir(WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('seletor-campo')));
        await tester.pumpAndSettle();
      }

      testWidgets('busca por trecho do nome, escolhe, aplica e limpa', (
        tester,
      ) async {
        _telaGrande(tester);
        await DadosSimulados.agendar(
          horario: HorarioEscolhido(
            quadra: DadosSimulados.quadraPorId('3')!,
            data: DateTime(2026, 12, 7),
            hora: 8,
          ),
          nome: 'Paula Teixeira',
          telefone: '31988887777',
        );
        await tester.pumpWidget(
          _app(AgendamentosPage(dataInicial: DateTime(2026, 12, 7))),
        );
        await tester.pumpAndSettle();

        // Começa em "Todas as quadras", seta para baixo.
        expect(valorDoCampo(tester), 'Todas as quadras');
        expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
        expect(find.byKey(const Key('seletor-painel')), findsNothing);

        await abrir(tester);
        expect(find.byKey(const Key('seletor-painel')), findsOneWidget);
        expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
        expect(find.text('Buscar por nome'), findsOneWidget);
        expect(opcao('Todas as quadras'), findsOneWidget);
        expect(opcao('Quadra 1'), findsOneWidget);
        expect(opcao('Quadra 3'), findsOneWidget);
        expect(marcada(tester, 'Todas as quadras'), isTrue);

        // Trecho do nome, sem diferenciar maiúsculas e acentos.
        await tester.enterText(
          find.byKey(const Key('seletor-busca')),
          'QUÁDRA 3',
        );
        await tester.pump();
        expect(opcao('Quadra 3'), findsOneWidget);
        expect(opcao('Quadra 1'), findsNothing);
        expect(opcao('Todas as quadras'), findsNothing);

        await tester.tap(opcao('Quadra 3'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('seletor-painel')), findsNothing);
        expect(valorDoCampo(tester), 'Quadra 3');

        // Ao reabrir, a busca está vazia e a opção atual vem marcada.
        await abrir(tester);
        expect(opcao('Quadra 1'), findsOneWidget);
        expect(marcada(tester, 'Quadra 3'), isTrue);
        expect(marcada(tester, 'Quadra 1'), isFalse);
        await tester.tapAt(const Offset(1400, 1150)); // fora do painel
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('seletor-painel')), findsNothing);

        await tester.tap(find.byKey(const Key('aplicar-filtros')));
        await tester.pumpAndSettle();
        expect(find.textContaining('1 reserva encontrada'), findsOneWidget);
        expect(find.text('Paula Teixeira'), findsOneWidget);
        expect(find.text('Maria Souza Lima'), findsNothing);

        // "Limpar" volta para "Todas as quadras".
        await tester.tap(find.byKey(const Key('limpar-filtros')));
        await tester.pumpAndSettle();
        expect(valorDoCampo(tester), 'Todas as quadras');
        expect(find.textContaining('3 reservas encontradas'), findsOneWidget);
      });

      testWidgets('busca sem resultado mostra "Nenhuma quadra encontrada"', (
        tester,
      ) async {
        _telaGrande(tester);
        await tester.pumpWidget(
          _app(AgendamentosPage(dataInicial: DateTime(2026, 12, 7))),
        );
        await tester.pumpAndSettle();

        await abrir(tester);
        await tester.enterText(find.byKey(const Key('seletor-busca')), 'xyz');
        await tester.pump();
        expect(find.text('Nenhuma quadra encontrada'), findsOneWidget);
        expect(opcao('Quadra 1'), findsNothing);

        // Apagar a busca mostra todas de novo.
        await tester.enterText(find.byKey(const Key('seletor-busca')), '');
        await tester.pump();
        expect(opcao('Todas as quadras'), findsOneWidget);
        expect(opcao('Quadra 1'), findsOneWidget);
      });
    });

    testWidgets('avisa quando não há agendamentos na data', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        _app(AgendamentosPage(dataInicial: DateTime(2026, 12, 10))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma reserva encontrada'), findsOneWidget);
      expect(find.byKey(const Key('sem-reservas')), findsOneWidget);
    });
  });

  group('T32: relatório por período', () {
    testWidgets(
      'CT08: lista as locações do período e o total, sem as de fora',
      (tester) async {
        _telaGrande(tester);
        await tester.pumpWidget(
          _app(
            RelatorioPage(
              deInicial: DateTime(2026, 12, 7),
              ateInicial: DateTime(2026, 12, 9),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Total do período: 5 locações · 5 horas reservadas'),
          findsOneWidget,
        );
        expect(find.text('2 quadras utilizadas'), findsOneWidget);
        expect(find.text('Quadra 1: 4 · Quadra 3: 1'), findsOneWidget);
        expect(find.text('Carlos Eduardo Dias'), findsNWidgets(2));
        expect(find.text('(31) 99999-0003'), findsOneWidget);
        // 12/12 e 21/12 estão fora do período.
        expect(find.text('Beatriz Nogueira Costa'), findsNothing);
        expect(find.text('Eduardo Martins Prado'), findsNothing);
        // T33: com locações, o botão de baixar o CSV (só o ícone, ao lado de
        // "Gerar relatório") fica ligado.
        expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('baixar-csv')))
              .onPressed,
          isNotNull,
        );
        expect(find.byTooltip('Baixar CSV'), findsOneWidget);
        // Com até 10 locações, não há paginação.
        expect(find.byKey(const Key('pagina-seguinte')), findsNothing);
      },
    );

    testWidgets('período sem locações mostra total zero', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        _app(
          RelatorioPage(
            deInicial: DateTime(2026, 11, 1),
            ateInicial: DateTime(2026, 11, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma locação neste período.'), findsOneWidget);
      expect(find.byKey(const Key('total-relatorio')), findsNothing);
      // Sem locações, o botão do CSV fica desligado.
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const Key('baixar-csv')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('mostra 10 locações por página, com a paginação', (
      tester,
    ) async {
      // Mais 8 reservas em 14/12 (Quadra 1, das 8h às 15h): 15 no período.
      final quadra = DadosSimulados.quadraPorId('1')!;
      for (var i = 0; i < 8; i++) {
        await DadosSimulados.agendar(
          horario: HorarioEscolhido(
            quadra: quadra,
            data: DateTime(2026, 12, 14),
            hora: 8 + i,
          ),
          nome: 'Cliente Extra $i',
          telefone: '(31) 98888-000$i',
        );
      }

      _telaGrande(tester);
      await tester.pumpWidget(
        _app(
          RelatorioPage(
            deInicial: DateTime(2026, 12, 1),
            ateInicial: DateTime(2026, 12, 31),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Uma linha da tabela = um "Ver detalhes".
      int linhas() => find.text('Ver detalhes').evaluate().length;

      expect(linhas(), 10);
      expect(find.text('Mostrando 1–10 de 15'), findsOneWidget);
      expect(
        find.text('Total do período: 15 locações · 15 horas reservadas'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('pagina:2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('pagina:2')));
      await tester.pumpAndSettle();
      expect(linhas(), 5);
      expect(find.text('Mostrando 11–15 de 15'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('pagina-seguinte')))
            .onPressed,
        isNull,
      );

      // Gerar de novo volta para a primeira página.
      await tester.ensureVisible(find.byKey(const Key('gerar-relatorio')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gerar-relatorio')));
      await tester.pumpAndSettle();
      expect(find.text('Mostrando 1–10 de 15'), findsOneWidget);
    });

    testWidgets('recusa período com data final antes da inicial', (
      tester,
    ) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        _app(
          RelatorioPage(
            deInicial: DateTime(2026, 12, 9),
            ateInicial: DateTime(2026, 12, 7),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('A data final deve ser igual ou depois da inicial.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('total-relatorio')), findsNothing);
    });
  });

  test('a linha do banco vira uma reserva com a quadra', () {
    final reserva = reservaDaLinha({
      'id': 'r1',
      'data': '2026-12-07',
      'hora_inicio': 17,
      'nome_cliente': 'Jasmin Cordeiro',
      'telefone_cliente': '31999991234',
      'quadras': {
        'id': 'q3',
        'nome': 'Quadra 3',
        'descricao': 'Rápida',
        'ativa': true,
      },
    });

    expect(reserva.horario.quadra.nome, 'Quadra 3');
    expect(reserva.horario.data, DateTime(2026, 12, 7));
    expect(reserva.horario.rotulo, '17:00 às 18:00');
    expect(reserva.telefone, '31999991234');
  });
}

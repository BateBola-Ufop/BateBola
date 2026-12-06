import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/agendamento_repositorio.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _telefone = '31977776666';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

String _caminho(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

/// Entra como jogador pelo botão "Entrar" do topo.
Future<void> _entrarComoJogador(WidgetTester tester) async {
  await _tocar(tester, find.byKey(const Key('entrar-topo')));
  await tester.enterText(_campo('entrada-jogador-nome'), 'Eduarda Gomes');
  await tester.enterText(_campo('entrada-jogador-telefone'), _telefone);
  await _tocar(tester, find.byKey(const Key('confirmar-entrada-jogador')));
}

Future<void> _abrirPerfil(WidgetTester tester) async {
  await _tocar(tester, find.byKey(const Key('avatar')));
  await _tocar(tester, find.byKey(const Key('perfil-avatar')));
}

/// Reserva da Quadra 1 em [data], com os convidados que aceitaram o convite.
Future<Reserva> _reservar(
  DateTime data, {
  List<String> convidados = const [],
}) async {
  final repositorio = AgendamentoRepositorio.atual;
  final quadra = (await repositorio.buscarQuadra('1'))!;
  final reserva = await repositorio.agendar(
    horario: HorarioEscolhido(quadra: quadra, data: data, hora: 10),
    nome: 'Eduarda Gomes',
    telefone: _telefone,
  );
  for (var i = 0; i < convidados.length; i++) {
    await repositorio.entrarNoConvite(
      codigo: reserva.codigo,
      nome: convidados[i],
      telefone: '3198888000$i',
    );
  }
  return reserva;
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    // Terça-feira, 9h.
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
    Autenticacao.atual = AutenticacaoSimulada();
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('"Meu perfil" do jogador abre a tela com os dados e o '
      'histórico de jogos', (tester) async {
    final reserva = (await tester.runAsync(
      () => _reservar(
        DateTime(2026, 12, 3),
        convidados: ['Jasmin Cordeiro', 'Ana Lima', 'Guilherme Faria'],
      ),
    ))!;
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirPerfil(tester);

    expect(_caminho(tester), '/perfil');
    expect(find.text('Editar perfil'), findsOneWidget);
    expect(find.byKey(const Key('perfil-nome-exibido')), findsOneWidget);
    expect(find.text('(31) 97777-6666'), findsWidgets);
    expect(
      find.textContaining('Seu histórico de jogos', findRichText: true),
      findsOne,
    );

    // O cartão mostra os amigos que aceitaram o convite.
    final cartao = find.byKey(ValueKey('jogo-${reserva.id}'));
    expect(cartao, findsOneWidget);
    expect(
      find.descendant(
        of: cartao,
        matching: find.text('3 amigos tenistas participaram'),
      ),
      findsOneWidget,
    );
    for (final inicial in ['J', 'A', 'G']) {
      expect(
        find.descendant(of: cartao, matching: find.text(inicial)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: cartao,
        matching: find.text('03/12/2026 · 10:00 às 11:00'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('perfil-jogos')),
        matching: find.text('01'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('jogo sem convidados avisa que ninguém aceitou ainda', (
    tester,
  ) async {
    final reserva = (await tester.runAsync(
      () => _reservar(DateTime(2026, 12, 4)),
    ))!;
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirPerfil(tester);

    expect(
      find.descendant(
        of: find.byKey(ValueKey('jogo-amigos-${reserva.id}')),
        matching: find.text('Nenhum amigo aceitou o convite ainda'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('próximo jogo tem "Copiar convite", que copia o convite', (
    tester,
  ) async {
    final reserva = (await tester.runAsync(
      () => _reservar(DateTime(2026, 12, 4)),
    ))!;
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
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirPerfil(tester);

    await _tocar(tester, find.byKey(ValueKey('copiar-convite-${reserva.id}')));
    expect(find.text('Convite copiado'), findsOneWidget);
    expect(copiado, contains(reserva.codigo));
  });

  testWidgets(
    'jogo em que a pessoa foi convidada leva a "Ver quem vai jogar"',
    (tester) async {
      final reserva = (await tester.runAsync(() async {
        final repositorio = AgendamentoRepositorio.atual;
        final quadra = (await repositorio.buscarQuadra('1'))!;
        final deOutra = await repositorio.agendar(
          horario: HorarioEscolhido(
            quadra: quadra,
            data: DateTime(2026, 12, 5),
            hora: 11,
          ),
          nome: 'Ana Lima',
          telefone: '31955554444',
        );
        await repositorio.entrarNoConvite(
          codigo: deOutra.codigo,
          nome: 'Eduarda Gomes',
          telefone: _telefone,
        );
        return deOutra;
      }))!;
      await _abrirApp(tester);
      await _entrarComoJogador(tester);
      await _abrirPerfil(tester);

      expect(
        find.byKey(ValueKey('copiar-convite-${reserva.id}')),
        findsNothing,
      );
      await _tocar(tester, find.byKey(ValueKey('ver-convite-${reserva.id}')));
      expect(_caminho(tester), '/convite/${reserva.codigo}');
    },
  );

  testWidgets('sem jogos, convida a reservar uma quadra', (tester) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirPerfil(tester);

    expect(find.byKey(const Key('historico-vazio')), findsOneWidget);
    await _tocar(tester, find.text('Reservar uma quadra'));
    expect(_caminho(tester), '/quadras');
  });

  testWidgets('salvar troca o nome mostrado no perfil e no avatar', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _entrarComoJogador(tester);
    await _abrirPerfil(tester);

    final salvar = find.byKey(const Key('perfil-salvar'));
    expect(tester.widget<FilledButton>(salvar).onPressed, isNull);

    await tester.enterText(_campo('perfil-nome'), 'Eduarda Gomes Camilo');
    await tester.pump();
    expect(tester.widget<FilledButton>(salvar).onPressed, isNotNull);
    await _tocar(tester, salvar);

    expect(find.byKey(const Key('perfil-salvo')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('perfil-nome-exibido'))).data,
      'Eduarda Gomes Camilo',
    );
    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(
      find.descendant(
        of: find.byKey(const Key('menu-avatar')),
        matching: find.text('Eduarda Gomes Camilo'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sem conta, /perfil volta para a lista de quadras', (
    tester,
  ) async {
    await _abrirApp(tester);
    GoRouter.of(tester.element(find.byKey(const Key('logo')))).go('/perfil');
    await tester.pumpAndSettle();
    expect(_caminho(tester), '/quadras');
  });
}

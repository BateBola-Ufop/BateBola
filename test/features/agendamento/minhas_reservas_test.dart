import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/features/agendamento/data/agendamento_supabase.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/data/reservas_do_aparelho.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 9h. As reservas do seed ficam na semana seguinte.
final _agora = DateTime(2026, 12, 1, 9);

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

String _caminho(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

Reserva _reservaExemplo({String id = 'r1'}) => Reserva(
  id: id,
  horario: HorarioEscolhido(
    quadra: const Quadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: 'Saibro',
      nomeEspaco: 'Clube Ouro Preto',
    ),
    data: DateTime(2026, 12, 10),
    hora: 18,
  ),
  nomeCliente: 'Ana Paula Reis',
  telefone: '31988887777',
);

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
    limparLocal();
  });

  tearDown(DadosSimulados.reiniciar);

  group('reservas do aparelho', () {
    test('a reserva vai e volta do armazenamento igual', () {
      final reserva = _reservaExemplo();
      final lida = Reserva.deJson(reserva.paraJson())!;

      expect(lida.id, reserva.id);
      expect(lida.horario.quadra.nome, 'Quadra 1');
      expect(lida.horario.quadra.nomeEspaco, 'Clube Ouro Preto');
      expect(lida.horario.data, DateTime(2026, 12, 10));
      expect(lida.horario.hora, 18);
      expect(lida.nomeCliente, reserva.nomeCliente);
      expect(lida.telefone, reserva.telefone);
    });

    test('guarda sem repetir e ignora dado estragado', () {
      ReservasDoAparelho.salvar(_reservaExemplo());
      ReservasDoAparelho.salvar(_reservaExemplo());
      ReservasDoAparelho.salvar(_reservaExemplo(id: 'r2'));
      expect(ReservasDoAparelho.listar().map((r) => r.id), ['r1', 'r2']);

      gravarLocal('batebola.minhas_reservas', 'não é json');
      expect(ReservasDoAparelho.listar(), isEmpty);
    });
  });

  group('consulta pelo telefone', () {
    test('traz todas as reservas do telefone, em ordem', () {
      final achadas = DadosSimulados.consultarReservas(
        telefone: '(31) 99999-0000',
      );
      expect(achadas, hasLength(2));
      expect(
        achadas.every((r) => r.nomeCliente == 'Carlos Eduardo Dias'),
        isTrue,
      );
      expect(achadas.first.horario.hora, lessThan(achadas.last.horario.hora));

      expect(
        DadosSimulados.consultarReservas(telefone: '+55 31 99999-0000'),
        hasLength(2),
      );
      expect(
        DadosSimulados.consultarReservas(telefone: '31911112222'),
        isEmpty,
      );
    });

    test('não traz reservas que já passaram', () async {
      final quadra = DadosSimulados.quadras.firstWhere((q) => q.ativa);
      final hoje = DadosSimulados.hoje();
      final hora = DadosSimulados.horariosLivres(quadra, hoje).last;
      await DadosSimulados.agendar(
        horario: HorarioEscolhido(quadra: quadra, data: hoje, hora: hora),
        nome: 'Ana Paula Reis',
        telefone: '31988887777',
      );
      expect(
        DadosSimulados.consultarReservas(telefone: '31988887777'),
        hasLength(1),
      );

      DadosSimulados.agora = () => _agora.add(const Duration(days: 1));
      expect(
        DadosSimulados.consultarReservas(telefone: '31988887777'),
        isEmpty,
      );
    });

    test('a linha do banco vira uma Reserva', () {
      final reserva = reservaDaConsulta({
        'agendamento_id': 'a1',
        'quadra_id': 'q1',
        'quadra_nome': 'Quadra Central',
        'nome_espaco': ' Clube Ouro Preto ',
        'data': '2026-12-10',
        'hora_inicio': 18,
        'nome_cliente': 'Ana Paula Reis',
      }, '(31) 98888-7777');

      expect(reserva.id, 'a1');
      expect(reserva.horario.quadra.nomeEspaco, 'Clube Ouro Preto');
      expect(reserva.horario.data, DateTime(2026, 12, 10));
      expect(reserva.horario.hora, 18);
      expect(reserva.telefone, '31988887777');
    });
  });

  testWidgets('CT11: reserva feita aparece em "Meu perfil"', (tester) async {
    await _abrirApp(tester);

    await _tocar(tester, find.byKey(const ValueKey('ver-horarios-1')));
    final hora = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('hora-');
    }).first;
    await _tocar(tester, hora);
    await _tocar(tester, find.byKey(const Key('reservar')));
    await tester.enterText(find.byType(TextFormField).at(0), 'Maria da Silva');
    await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
    await _tocar(tester, find.byKey(const Key('revisar')));
    await _tocar(tester, find.byKey(const Key('concluir')));
    expect(find.text('Reserva confirmada!'), findsOneWidget);

    await _tocar(tester, find.byKey(const Key('avatar')));
    await _tocar(tester, find.byKey(const Key('entrar-avatar')));
    await tester.enterText(find.byType(TextFormField).at(0), 'Maria da Silva');
    await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
    await _tocar(tester, find.byKey(const Key('confirmar-entrada-jogador')));

    // Depois do login, a pessoa vai para a lista de quadras (não existe mais
    // a tela "Minhas reservas").
    expect(_caminho(tester), '/quadras');
    expect(find.text('Minhas reservas'), findsNothing);
    expect(find.byKey(const Key('entrar-topo')), findsNothing);

    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(
      find.descendant(
        of: find.byKey(const Key('menu-avatar')),
        matching: find.text('Maria da Silva'),
      ),
      findsOneWidget,
    );
    await _tocar(tester, find.byKey(const Key('perfil-avatar')));
    expect(_caminho(tester), '/perfil');
    // As reservas ficam no histórico de jogos do perfil.
    expect(find.byKey(const Key('titulo-historico')), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('jogo-');
      }),
      findsWidgets,
    );

    await _tocar(tester, find.byKey(const Key('avatar')));
    await _tocar(tester, find.byKey(const Key('sair')));
    expect(find.byKey(const Key('entrar-topo')), findsOneWidget);
  });

  testWidgets('o endereço antigo /minhas-reservas leva ao "Meu perfil"', (
    tester,
  ) async {
    await _abrirApp(tester);
    final rotas = GoRouter.of(tester.element(find.byKey(const Key('logo'))));

    // Sem conta, o perfil volta para a lista de quadras.
    rotas.go('/minhas-reservas');
    await tester.pumpAndSettle();
    expect(_caminho(tester), '/quadras');

    await _tocar(tester, find.byKey(const Key('entrar-topo')));
    await tester.enterText(find.byType(TextFormField).at(0), 'Maria da Silva');
    await tester.enterText(find.byType(TextFormField).at(1), '31999998888');
    await _tocar(tester, find.byKey(const Key('confirmar-entrada-jogador')));
    rotas.go('/minhas-reservas');
    await tester.pumpAndSettle();
    expect(_caminho(tester), '/perfil');
  });
}

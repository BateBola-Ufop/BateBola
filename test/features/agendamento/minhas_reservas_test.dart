import 'dart:math';

import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/data/reservas_do_aparelho.dart';
import 'package:batebola/features/agendamento/domain/google_agenda.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/agendamento/presentation/pages/minhas_reservas_page.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 9h. A semana do seed começa na segunda, 30/11.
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

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

/// Reserva do seed: Maria Souza Lima, Quadra 1, dia 7 (segunda seguinte), 9h.
final _codigoMaria = DadosSimulados.codigoDoSeed(7, '1', 9);

Reserva _reservaExemplo({String id = 'r1', String codigo = 'K7M2QX'}) =>
    Reserva(
      id: id,
      codigo: codigo,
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

  group('código da reserva', () {
    test('tem 6 caracteres do alfabeto sem símbolos parecidos', () {
      final aleatorio = Random(42);
      for (var i = 0; i < 200; i++) {
        final codigo = gerarCodigoReserva(aleatorio);
        expect(codigo, hasLength(6));
        expect(codigo.split('').every(alfabetoCodigoReserva.contains), isTrue);
        expect(codigo, isNot(matches(RegExp('[01OIL]'))));
      }
    });

    test('a busca aceita minúsculas, espaços e hífen', () {
      expect(normalizarCodigoReserva(' k7m-2qx '), 'K7M2QX');
    });

    test('validação do campo de código', () {
      expect(validarCodigoReserva(''), isNotNull);
      expect(validarCodigoReserva('ABC'), isNotNull);
      expect(validarCodigoReserva('k7m2qx'), isNull);
    });
  });

  group('reservas do aparelho', () {
    test('a reserva vai e volta do armazenamento igual', () {
      final reserva = _reservaExemplo();
      final lida = Reserva.deJson(reserva.paraJson())!;

      expect(lida.id, reserva.id);
      expect(lida.codigo, reserva.codigo);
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
      ReservasDoAparelho.salvar(_reservaExemplo(id: 'r2', codigo: 'ABCDEF'));
      expect(ReservasDoAparelho.listar().map((r) => r.id), ['r1', 'r2']);

      gravarLocal('batebola.minhas_reservas', 'não é json');
      expect(ReservasDoAparelho.listar(), isEmpty);
    });
  });

  group('consulta por telefone e código', () {
    test('acha só com o telefone e o código certos', () {
      final achada = DadosSimulados.consultarReserva(
        telefone: '(31) 99999-0001',
        codigo: _codigoMaria.toLowerCase(),
      );
      expect(achada?.nomeCliente, 'Maria Souza Lima');

      expect(
        DadosSimulados.consultarReserva(
          telefone: '+55 31 99999-0001',
          codigo: _codigoMaria,
        ),
        isNotNull,
      );
      expect(
        DadosSimulados.consultarReserva(
          telefone: '31999990002',
          codigo: _codigoMaria,
        ),
        isNull,
      );
    });

    test('o Google Agenda leva o código', () {
      final link = linkGoogleAgenda(_reservaExemplo()).toString();
      expect(Uri.decodeFull(link), contains('K7M2QX'));
    });
  });

  testWidgets('CT11: reserva feita aparece com código em Minhas reservas', (
    tester,
  ) async {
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

    final codigo = tester
        .widget<SelectableText>(find.byKey(const Key('codigo-reserva')))
        .data!;
    expect(codigo, hasLength(6));

    await _tocar(tester, find.byKey(const Key('minhas-reservas-topo')));

    expect(find.byKey(const Key('sem-reservas')), findsNothing);
    expect(find.textContaining('Código $codigo'), findsOneWidget);
  });

  testWidgets('busca por telefone e código, e avisa quando não acha', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _tocar(tester, find.byKey(const Key('minhas-reservas-topo')));
    expect(find.byKey(const Key('sem-reservas')), findsOneWidget);

    await tester.enterText(_campo('busca-telefone'), '31999990001');
    await tester.enterText(_campo('busca-codigo'), 'ZZZZZZ');
    await _tocar(tester, find.byKey(const Key('buscar-reserva')));
    expect(find.byKey(const Key('erro-busca')), findsOneWidget);

    await tester.enterText(_campo('busca-codigo'), _codigoMaria);
    await _tocar(tester, find.byKey(const Key('buscar-reserva')));
    expect(find.byKey(const Key('erro-busca')), findsNothing);
    expect(find.textContaining('Código $_codigoMaria'), findsOneWidget);
    expect(find.textContaining('Maria Souza Lima'), findsOneWidget);
  });
}

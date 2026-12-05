import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/features/agendamento/data/agendamento_supabase.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/agendamento_erro.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/agendamento/presentation/pages/confirmacao_page.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Terça-feira, 9h. A reserva da Maria (seed) é na segunda seguinte, 9h.
final _agora = DateTime(2026, 12, 1, 9);
final _codigoMaria = DadosSimulados.codigoDoSeed(7, '1', 9);

Future<void> _entrar(String nome, String telefone, {String? codigo}) =>
    DadosSimulados.entrarNoConvite(
      codigo: codigo ?? _codigoMaria,
      nome: nome,
      telefone: telefone,
    );

Matcher _erro(CodigoErroAgendamento codigo) => throwsA(
  isA<AgendamentoException>().having((e) => e.codigo, 'codigo', codigo),
);

Future<void> _abrirConvite(WidgetTester tester, String codigo) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go('/convite/$codigo');
  await tester.pumpAndSettle();
}

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
    limparLocal();
  });

  tearDown(DadosSimulados.reiniciar);

  group('regras do convite', () {
    test('mostra a reserva com o primeiro nome e as vagas', () async {
      await _entrar('Pedro Henrique Alves', '31988880001');

      final convite = DadosSimulados.verConvite(_codigoMaria.toLowerCase())!;
      expect(convite.quadraNome, 'Quadra 1');
      expect(convite.hora, 9);
      expect(convite.responsavel, 'Maria');
      expect(convite.convidados, ['Pedro']);
      expect(convite.vagas, 2);
      expect(convite.encerrado, isFalse);
    });

    test('aceita até 3 amigos', () async {
      await _entrar('Pedro Alves', '31988880001');
      await _entrar('Lucas Souza', '31988880002');
      await _entrar('Rita Lima', '31988880003');

      expect(DadosSimulados.verConvite(_codigoMaria)!.lotado, isTrue);
      expect(
        _entrar('Bia Costa', '31988880004'),
        _erro(CodigoErroAgendamento.conviteLotado),
      );
    });

    test('o mesmo telefone não confirma duas vezes', () async {
      await _entrar('Pedro Alves', '31988880001');
      expect(
        _entrar('Pedro de novo', '+55 31 98888-0001'),
        _erro(CodigoErroAgendamento.jaConfirmado),
      );
      // Quem reservou já está no jogo.
      expect(
        _entrar('Maria', '31999990001'),
        _erro(CodigoErroAgendamento.jaConfirmado),
      );
    });

    test('recusa código errado e dados faltando', () {
      expect(DadosSimulados.verConvite('ZZZZZZ'), isNull);
      expect(
        _entrar('Pedro Alves', '31988880001', codigo: 'ZZZZZZ'),
        _erro(CodigoErroAgendamento.conviteInvalido),
      );
      expect(
        _entrar('P', '31988880001'),
        _erro(CodigoErroAgendamento.dadosObrigatorios),
      );
      expect(
        _entrar('Pedro Alves', '3198888'),
        _erro(CodigoErroAgendamento.dadosObrigatorios),
      );
    });

    test('recusa quando o jogo já começou', () async {
      final quadra = DadosSimulados.quadras.firstWhere((q) => q.ativa);
      final hoje = DadosSimulados.hoje();
      final hora = DadosSimulados.horariosLivres(quadra, hoje).first;
      final reserva = await DadosSimulados.agendar(
        horario: HorarioEscolhido(quadra: quadra, data: hoje, hora: hora),
        nome: 'Ana Paula Reis',
        telefone: '31988887777',
      );
      expect(DadosSimulados.verConvite(reserva.codigo)!.encerrado, isFalse);

      DadosSimulados.agora = () => DateTime(2026, 12, 1, hora, 5);
      expect(DadosSimulados.verConvite(reserva.codigo)!.encerrado, isTrue);
      expect(
        _entrar('Pedro Alves', '31988880001', codigo: reserva.codigo),
        _erro(CodigoErroAgendamento.conviteEncerrado),
      );
    });

    test('quem reservou vê o nome completo de quem confirmou', () async {
      await _entrar('Pedro Henrique Alves', '31988880001');

      final porReserva = DadosSimulados.convidadosDoTelefone('31999990001');
      expect(porReserva.values.single, ['Pedro Henrique Alves']);
      expect(DadosSimulados.convidadosDoTelefone('31999990002'), isEmpty);
    });
  });

  group('o convidado vê os jogos', () {
    test(
      'acha os jogos em que confirmou, com o nome de quem reservou',
      () async {
        await _entrar('Pedro Henrique Alves', '31988880001');

        final jogos = DadosSimulados.reservasComoConvidado('+55 31 98888-0001');
        expect(jogos, hasLength(1));
        expect(jogos.single.nomeCliente, 'Maria');
        expect(jogos.single.codigo, _codigoMaria);
        expect(jogos.single.horario.quadra.nome, 'Quadra 1');

        expect(DadosSimulados.reservasComoConvidado('31988880002'), isEmpty);
      },
    );

    test('jogo que já passou sai da lista', () async {
      final quadra = DadosSimulados.quadras.firstWhere((q) => q.ativa);
      final hoje = DadosSimulados.hoje();
      final hora = DadosSimulados.horariosLivres(quadra, hoje).last;
      final reserva = await DadosSimulados.agendar(
        horario: HorarioEscolhido(quadra: quadra, data: hoje, hora: hora),
        nome: 'Ana Paula Reis',
        telefone: '31988887777',
      );
      await _entrar('Pedro Alves', '31988880001', codigo: reserva.codigo);
      expect(DadosSimulados.reservasComoConvidado('31988880001'), hasLength(1));

      DadosSimulados.agora = () => _agora.add(const Duration(days: 1));
      expect(DadosSimulados.reservasComoConvidado('31988880001'), isEmpty);
    });

    test('a linha do banco usa o nome de quem reservou', () {
      final reserva = reservaComoConvidado({
        'agendamento_id': 'a1',
        'codigo': 'K7M2QX',
        'quadra_id': 'q1',
        'quadra_nome': 'Quadra Central',
        'nome_espaco': 'Clube Ouro Preto',
        'data': '2026-12-10',
        'hora_inicio': 18,
        'responsavel': 'Ana',
      }, '(31) 98888-0001');

      expect(reserva.nomeCliente, 'Ana');
      expect(reserva.codigo, 'K7M2QX');
      expect(reserva.telefone, '31988880001');
    });
  });

  test('a linha de ver_convite vira um Convite', () {
    final convite = conviteDaLinha({
      'codigo': 'K7M2QX',
      'quadra_nome': 'Quadra Central',
      'nome_espaco': ' Clube Ouro Preto ',
      'data': '2026-12-10',
      'hora_inicio': 18,
      'responsavel': 'Ana',
      'convidados': ['Pedro', 'Rita'],
      'vagas': 1,
      'encerrado': false,
    });

    expect(convite.nomeEspaco, 'Clube Ouro Preto');
    expect(convite.data, DateTime(2026, 12, 10));
    expect(convite.convidados, ['Pedro', 'Rita']);
    expect(convite.vagas, 1);
  });

  test('o texto do convite leva ao link da reserva', () {
    final reserva = Reserva(
      id: 'r1',
      codigo: 'K7M2QX',
      horario: HorarioEscolhido(
        quadra: const Quadra(id: '1', nome: 'Quadra 1', descricao: ''),
        data: DateTime(2026, 12, 10),
        hora: 18,
      ),
      nomeCliente: 'Ana Paula Reis',
      telefone: '31988887777',
    );
    expect(textoConvite(reserva), contains('/convite/K7M2QX'));
    expect(textoConvite(reserva), contains('Confirme sua presença'));
  });

  testWidgets('CT12: amigo abre o link e confirma presença', (tester) async {
    await _abrirConvite(tester, _codigoMaria);

    expect(find.text('Maria te chamou para jogar tênis'), findsOneWidget);
    expect(find.text('Vai jogar? Restam 3 lugares.'), findsOneWidget);

    await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
    await tester.enterText(_campo('convite-telefone'), '31988880001');
    await tester.ensureVisible(find.byKey(const Key('confirmar-presenca')));
    await tester.tap(find.byKey(const Key('confirmar-presenca')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
    expect(find.text('Pedro'), findsOneWidget);

    // Quem reservou vê o amigo em Minhas reservas.
    await tester.tap(find.byKey(const Key('minhas-reservas-topo')));
    await tester.pumpAndSettle();
    await tester.enterText(_campo('busca-telefone'), '31999990001');
    await tester.ensureVisible(find.byKey(const Key('buscar-reserva')));
    await tester.tap(find.byKey(const Key('buscar-reserva')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Confirmados: Pedro Alves'), findsOneWidget);
  });

  testWidgets('CT13: o convidado vê o jogo em Minhas reservas', (tester) async {
    // Fora do relógio falso do teste de tela: a confirmação tem um atraso.
    await tester.runAsync(() => _entrar('Pedro Alves', '31988880001'));
    await _abrirConvite(tester, _codigoMaria);

    await tester.tap(find.byKey(const Key('minhas-reservas-topo')));
    await tester.pumpAndSettle();
    await tester.enterText(_campo('busca-telefone'), '31988880001');
    await tester.ensureVisible(find.byKey(const Key('buscar-reserva')));
    await tester.tap(find.byKey(const Key('buscar-reserva')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nenhuma-encontrada')), findsNothing);
    expect(find.text('Jogos em que você foi convidado'), findsOneWidget);
    expect(find.textContaining('Convite de Maria'), findsOneWidget);

    // "Ver quem vai jogar" abre o convite, com o convidado na lista.
    final verConvite = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('ver-convite-');
    });
    await tester.ensureVisible(verConvite);
    await tester.tap(verConvite);
    await tester.pumpAndSettle();
    expect(find.text('Maria te chamou para jogar tênis'), findsOneWidget);
    expect(find.text('Pedro'), findsOneWidget);
  });

  testWidgets('link com código errado avisa', (tester) async {
    await _abrirConvite(tester, 'ZZZZZZ');
    expect(find.byKey(const Key('convite-invalido')), findsOneWidget);
  });

  testWidgets('mostra o erro do banco no formulário', (tester) async {
    await _abrirConvite(tester, _codigoMaria);

    await tester.enterText(_campo('convite-nome'), 'Maria');
    await tester.enterText(_campo('convite-telefone'), '31999990001');
    await tester.ensureVisible(find.byKey(const Key('confirmar-presenca')));
    await tester.tap(find.byKey(const Key('confirmar-presenca')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('erro-convite')), findsOneWidget);
    expect(find.byKey(const Key('presenca-confirmada')), findsNothing);
  });
}

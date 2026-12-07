import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/features/agendamento/data/agendamento_repositorio.dart';
import 'package:batebola/features/agendamento/data/agendamento_simulado.dart';
import 'package:batebola/features/agendamento/data/agendamento_supabase.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/agendamento_erro.dart';
import 'package:batebola/features/agendamento/domain/convite.dart';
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

Future<void> _abrirConvite(
  WidgetTester tester,
  String codigo, {
  Size tela = const Size(1440, 900),
}) async {
  tester.view.physicalSize = tela;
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

Future<void> _abrirJogos(
  WidgetTester tester,
  String nome,
  String telefone,
) async {
  await tester.tap(find.byKey(const Key('entrar-topo')));
  await tester.pumpAndSettle();
  await tester.enterText(_campo('entrada-jogador-nome'), nome);
  await tester.enterText(_campo('entrada-jogador-telefone'), telefone);
  await tester.tap(find.byKey(const Key('confirmar-entrada-jogador')));
  await tester.pumpAndSettle();
  // As reservas e os convites ficam no "Meu perfil".
  await tester.tap(find.byKey(const Key('avatar')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('perfil-avatar')));
  await tester.pumpAndSettle();
}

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

  group('telas do convite (G01 a G04)', () {
    testWidgets('G01 mostra o jogo e quem já confirmou, sem login', (
      tester,
    ) async {
      await tester.runAsync(() => _entrar('Pedro Alves', '31988880001'));
      await _abrirConvite(tester, _codigoMaria);

      expect(find.byKey(const Key('titulo-convite')), findsOneWidget);
      expect(
        find.textContaining('Você quer jogar tênis com', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Responsável pela reserva'), findsOneWidget);
      // No bloco "Responsável pela reserva" e na lista.
      expect(find.text('Maria'), findsNWidgets(2));
      expect(find.text('Pedro'), findsOneWidget);
      expect(find.text('Restam 2 lugares.'), findsOneWidget);
      // Endereço e foto vêm dos dados públicos da quadra.
      expect(find.byKey(const Key('endereco-convite')), findsOneWidget);
      expect(find.byKey(const Key('entrar-topo')), findsOneWidget);
    });

    testWidgets('Aceitar abre o formulário (G02) e Voltar retorna à G01', (
      tester,
    ) async {
      await _abrirConvite(tester, _codigoMaria);

      await _tocar(tester, const Key('aceitar-convite'));
      expect(find.byKey(const Key('titulo-formulario')), findsOneWidget);
      expect(find.byKey(const Key('convite-nome')), findsOneWidget);
      expect(find.byKey(const Key('convite-telefone')), findsOneWidget);
      expect(find.byKey(const Key('cartao-jogo')), findsOneWidget);

      await _tocar(tester, const Key('voltar-convite'));
      expect(find.byKey(const Key('titulo-convite')), findsOneWidget);
      expect(find.byKey(const Key('convite-nome')), findsNothing);
    });

    testWidgets('o formulário valida nome, telefone e DDD', (tester) async {
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));

      await _tocar(tester, const Key('confirmar-presenca'));
      expect(find.text('Informe seu nome completo'), findsOneWidget);
      expect(find.text('Informe o telefone'), findsOneWidget);

      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '20988880001');
      await _tocar(tester, const Key('confirmar-presenca'));
      expect(find.text('DDD inválido. Confira o número'), findsOneWidget);
      expect(DadosSimulados.verConvite(_codigoMaria)!.convidados, isEmpty);
    });

    testWidgets('CT12: confirmar grava uma vez, atualiza a lista e marca '
        '"Você"', (tester) async {
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));

      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      // Enter no telefone envia, como o botão.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Retorno visual: o modal de presença confirmada.
      expect(
        find.byKey(const Key('modal-presenca-confirmada')),
        findsOneWidget,
      );
      expect(
        find.text('Seu nome já está na lista de convidados.'),
        findsWidgets,
      );
      await _tocar(tester, const Key('fechar-presenca-confirmada'));
      expect(find.byKey(const Key('modal-presenca-confirmada')), findsNothing);

      expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
      expect(find.byKey(const Key('linha-voce')), findsOneWidget);
      expect(find.text('Você'), findsOneWidget);
      expect(find.text('Restam 2 lugares.'), findsOneWidget);
      expect(find.text('Continue no BateBola'), findsOneWidget);
      expect(find.byKey(const Key('entrar-proprietario-convite')), findsOne);
      final convite = DadosSimulados.verConvite(_codigoMaria)!;
      expect(convite.convidados, ['Pedro']);

      // Quem reservou vê o amigo no "Meu perfil".
      await _abrirJogos(tester, 'Maria Oliveira', '31999990001');
      expect(find.text('1 amigo tenista participou'), findsOneWidget);
    });

    testWidgets('a lista mostra quem confirmou mesmo se a leitura do '
        'servidor vier atrasada', (tester) async {
      final anterior = AgendamentoRepositorio.atual;
      AgendamentoRepositorio.atual = _LeituraAtrasada();
      addTearDown(() => AgendamentoRepositorio.atual = anterior);
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      await tester.tap(find.byKey(const Key('confirmar-presenca')));
      // Releituras com espera entre elas.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('modal-presenca-confirmada')),
        findsOneWidget,
      );
      await _tocar(tester, const Key('fechar-presenca-confirmada'));
      expect(find.byKey(const Key('linha-voce')), findsOneWidget);
      expect(find.text('Restam 2 lugares.'), findsOneWidget);
    });

    testWidgets('o convidado que completa o jogo vê a presença confirmada', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await _entrar('Arda Lima', '31988880001');
        await _entrar('Guilherme Reis', '31988880002');
      });
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Vitor');
      await tester.enterText(_campo('convite-telefone'), '12345678978');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(
        find.byKey(const Key('modal-presenca-confirmada')),
        findsOneWidget,
      );
      await _tocar(tester, const Key('fechar-presenca-confirmada'));
      expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
      expect(find.byKey(const Key('linha-voce')), findsOneWidget);
      expect(find.text('O jogo está completo.'), findsOneWidget);
      expect(find.byKey(const Key('confirmar-presenca')), findsNothing);
    });

    testWidgets('"telefone já confirmado" com o nome já na lista conta como '
        'presença confirmada', (tester) async {
      final anterior = AgendamentoRepositorio.atual;
      AgendamentoRepositorio.atual = _GravaERecusa();
      addTearDown(() => AgendamentoRepositorio.atual = anterior);
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(find.byKey(const Key('erro-convite')), findsNothing);
      expect(
        find.byKey(const Key('modal-presenca-confirmada')),
        findsOneWidget,
      );
      await _tocar(tester, const Key('fechar-presenca-confirmada'));
      expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
      expect(find.text('Restam 2 lugares.'), findsOneWidget);
    });

    testWidgets('"telefone já confirmado" sem o nome na lista continua sendo '
        'erro', (tester) async {
      await tester.runAsync(() => _entrar('Lucas Souza', '31988880001'));
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(
        find.text('Este telefone já está confirmado neste jogo.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('modal-presenca-confirmada')), findsNothing);
    });

    testWidgets('se a releitura falhar, a tela avança mesmo assim', (
      tester,
    ) async {
      final anterior = AgendamentoRepositorio.atual;
      final repositorio = _ReleituraFalha();
      AgendamentoRepositorio.atual = repositorio;
      addTearDown(() => AgendamentoRepositorio.atual = anterior);
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      repositorio.falhar = true;
      await tester.tap(find.byKey(const Key('confirmar-presenca')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('modal-presenca-confirmada')),
        findsOneWidget,
      );
      await _tocar(tester, const Key('fechar-presenca-confirmada'));
      expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
      expect(find.byKey(const Key('linha-voce')), findsOneWidget);
    });

    testWidgets('com primeiro nome repetido, marca "Você" se a lista nova '
        'for a antiga mais um', (tester) async {
      await tester.runAsync(() => _entrar('Pedro Alves', '31988880001'));
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Souza');
      await tester.enterText(_campo('convite-telefone'), '31988880002');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
      // A lista nova é a antiga mais "Pedro": ainda dá para saber qual é.
      expect(find.byKey(const Key('linha-voce')), findsOneWidget);
      expect(find.text('Pedro'), findsNWidgets(2));
    });

    testWidgets('se outra pessoa confirma junto, nenhuma linha vira "Você"', (
      tester,
    ) async {
      final anterior = AgendamentoRepositorio.atual;
      AgendamentoRepositorio.atual = _OutroConfirmaJunto();
      addTearDown(() => AgendamentoRepositorio.atual = anterior);

      await _confirmarPedro(tester);

      expect(find.byKey(const Key('linha-voce')), findsNothing);
      expect(
        find.text(
          'Sua presença está confirmada e seu nome já está na lista de '
          'convidados.',
        ),
        findsOneWidget,
      );
      // A lista é a que o servidor devolveu.
      expect(find.text('Pedro'), findsOneWidget);
      expect(find.text('Joana'), findsOneWidget);
    });

    testWidgets('erro do servidor fica no formulário e preserva os dados', (
      tester,
    ) async {
      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));

      // O telefone de quem reservou já está no jogo.
      await tester.enterText(_campo('convite-nome'), 'Maria Oliveira');
      await tester.enterText(_campo('convite-telefone'), '31999990001');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(
        find.text('Este telefone já está confirmado neste jogo.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('presenca-confirmada')), findsNothing);
      expect(find.text('Maria Oliveira'), findsOneWidget);
      expect(find.text('(31) 99999-0001'), findsOneWidget);
    });

    testWidgets('falha de conexão avisa sem perder os dados', (tester) async {
      final anterior = AgendamentoRepositorio.atual;
      AgendamentoRepositorio.atual = _SemConexao();
      addTearDown(() => AgendamentoRepositorio.atual = anterior);

      await _abrirConvite(tester, _codigoMaria);
      await _tocar(tester, const Key('aceitar-convite'));
      await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
      await tester.enterText(_campo('convite-telefone'), '31988880001');
      await _tocar(tester, const Key('confirmar-presenca'));

      expect(find.byKey(const Key('erro-convite')), findsOneWidget);
      expect(find.textContaining('conexão'), findsOneWidget);
      expect(find.text('Pedro Alves'), findsOneWidget);
    });

    testWidgets('Ignorar leva à G04 sem ocupar vaga e dá para voltar', (
      tester,
    ) async {
      await _abrirConvite(tester, _codigoMaria);

      await _tocar(tester, const Key('ignorar-convite'));
      expect(find.byKey(const Key('convite-ignorado')), findsOneWidget);
      expect(find.text('Sua presença não foi confirmada.'), findsOneWidget);
      expect(find.byKey(const Key('cartao-jogo')), findsOneWidget);
      expect(DadosSimulados.verConvite(_codigoMaria)!.vagas, 3);

      await _tocar(tester, const Key('voltar-convite'));
      expect(find.byKey(const Key('titulo-convite')), findsOneWidget);
      expect(find.text('Restam 3 lugares.'), findsOneWidget);

      await _tocar(tester, const Key('ignorar-convite'));
      await _tocar(tester, const Key('acessar-site'));
      expect(_endereco(tester), '/quadras');
    });

    testWidgets('jogo lotado não oferece o formulário', (tester) async {
      await tester.runAsync(() async {
        await _entrar('Pedro Alves', '31988880001');
        await _entrar('Ana Lima', '31988880002');
        await _entrar('Rui Costa', '31988880003');
      });
      await _abrirConvite(tester, _codigoMaria);

      expect(find.byKey(const Key('convite-lotado')), findsOneWidget);
      expect(find.byKey(const Key('aceitar-convite')), findsNothing);
    });

    testWidgets('jogo encerrado não oferece o formulário', (tester) async {
      final quadra = DadosSimulados.quadras.firstWhere((q) => q.ativa);
      final hoje = DadosSimulados.hoje();
      final hora = DadosSimulados.horariosLivres(quadra, hoje).first;
      final reserva = await tester.runAsync(
        () => DadosSimulados.agendar(
          horario: HorarioEscolhido(quadra: quadra, data: hoje, hora: hora),
          nome: 'Ana Paula Reis',
          telefone: '31988887777',
        ),
      );
      DadosSimulados.agora = () => DateTime(2026, 12, 1, hora, 5);
      await _abrirConvite(tester, reserva!.codigo);

      expect(find.byKey(const Key('convite-encerrado')), findsOneWidget);
      expect(find.byKey(const Key('aceitar-convite')), findsNothing);
    });

    testWidgets('link com código errado avisa', (tester) async {
      await _abrirConvite(tester, 'ZZZZZZ');
      expect(find.byKey(const Key('convite-invalido')), findsOneWidget);
    });

    testWidgets('"Entrar" da G03 usa o acesso de jogador e leva ao perfil', (
      tester,
    ) async {
      await _confirmarPedro(tester);

      await _tocar(tester, const Key('entrar-jogador-convite'));
      await tester.enterText(_campo('entrada-jogador-nome'), 'Pedro Alves');
      await tester.enterText(_campo('entrada-jogador-telefone'), '31988880001');
      await _tocar(tester, const Key('confirmar-entrada-jogador'));

      expect(_endereco(tester), '/perfil');
      expect(find.text('Você foi pelo convite de Maria'), findsOneWidget);
    });

    testWidgets('"Entrar como proprietário" abre o acesso do proprietário', (
      tester,
    ) async {
      await _confirmarPedro(tester);

      await _tocar(tester, const Key('entrar-proprietario-convite'));
      expect(find.byKey(const Key('modal-acesso-proprietario')), findsOne);
    });

    testWidgets('no celular, uma coluna sem rolagem lateral, com o formulário '
        'antes do resumo', (tester) async {
      await _abrirConvite(tester, _codigoMaria, tela: const Size(390, 844));
      expect(tester.takeException(), isNull);
      // G01: dados do jogo antes da decisão.
      expect(
        tester.getTopLeft(find.byKey(const Key('cartao-jogo'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('aceitar-convite'))).dy,
        ),
      );
      expect(
        tester.getSize(find.byKey(const Key('aceitar-convite'))).width,
        greaterThan(340),
      );

      await _tocar(tester, const Key('aceitar-convite'));
      expect(
        tester.getTopLeft(find.byKey(const Key('convite-nome'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('cartao-jogo'))).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('CT13: o convidado vê o jogo no "Meu perfil"', (tester) async {
    // Fora do relógio falso do teste de tela: a confirmação tem um atraso.
    await tester.runAsync(() => _entrar('Pedro Alves', '31988880001'));
    await _abrirConvite(tester, _codigoMaria);

    await _abrirJogos(tester, 'Pedro Alves', '31988880001');

    expect(find.text('Você foi pelo convite de Maria'), findsOneWidget);

    // "Ver quem vai jogar" abre o convite, com o convidado na lista.
    final verConvite = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('ver-convite-');
    });
    await tester.ensureVisible(verConvite);
    await tester.tap(verConvite);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('titulo-convite')), findsOneWidget);
    expect(find.text('Pedro'), findsOneWidget);
  });
}

Future<void> _tocar(WidgetTester tester, Key chave) async {
  await tester.ensureVisible(find.byKey(chave));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(chave));
  await tester.pumpAndSettle();
}

String _endereco(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

Future<void> _confirmarPedro(WidgetTester tester) async {
  await _abrirConvite(tester, _codigoMaria);
  await _tocar(tester, const Key('aceitar-convite'));
  await tester.enterText(_campo('convite-nome'), 'Pedro Alves');
  await tester.enterText(_campo('convite-telefone'), '31988880001');
  await _tocar(tester, const Key('confirmar-presenca'));
  await _tocar(tester, const Key('fechar-presenca-confirmada'));
  expect(find.byKey(const Key('presenca-confirmada')), findsOneWidget);
}

/// Repositório simulado cuja confirmação falha como sem internet.
class _SemConexao extends AgendamentoSimulado {
  @override
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) async => throw Exception('sem internet');
}

/// Repositório simulado em que outra pessoa confirma no mesmo instante.
class _OutroConfirmaJunto extends AgendamentoSimulado {
  @override
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) async {
    await super.entrarNoConvite(codigo: codigo, nome: nome, telefone: telefone);
    await DadosSimulados.entrarNoConvite(
      codigo: codigo,
      nome: 'Joana Prado',
      telefone: '31988889999',
    );
  }
}

/// Repositório cuja leitura do convite não traz o nome novo logo depois de
/// confirmar (como uma leitura atrasada no servidor).
class _LeituraAtrasada extends AgendamentoSimulado {
  Convite? _antes;

  @override
  Future<Convite?> verConvite(String codigo) async {
    final convite = await super.verConvite(codigo);
    // A primeira leitura vale para todas as seguintes.
    return _antes ??= convite;
  }
}

/// Grava a presença e, mesmo assim, responde "telefone já confirmado", como
/// quando o primeiro envio foi gravado sem a tela avançar.
class _GravaERecusa extends AgendamentoSimulado {
  @override
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) async {
    await super.entrarNoConvite(codigo: codigo, nome: nome, telefone: telefone);
    throw const AgendamentoException(
      CodigoErroAgendamento.jaConfirmado,
      'Este telefone já está confirmado neste jogo.',
    );
  }
}

/// Depois de [falhar], toda leitura do convite dá erro.
class _ReleituraFalha extends AgendamentoSimulado {
  bool falhar = false;

  @override
  Future<Convite?> verConvite(String codigo) async {
    if (falhar) throw Exception('sem conexão');
    return super.verConvite(codigo);
  }
}

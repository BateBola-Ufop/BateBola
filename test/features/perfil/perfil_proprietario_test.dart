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

Future<void> _abrirPerfil(WidgetTester tester, {double largura = 1440}) async {
  tester.view.physicalSize = Size(largura, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byKey(const Key('logo')))).go('/perfil');
  await tester.pumpAndSettle();
}

Finder _campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  late AutenticacaoSimulada auth;

  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
    auth = AutenticacaoSimulada(logado: true);
    Autenticacao.atual = auth;
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('mostra o perfil completo e o histórico vazio', (tester) async {
    await auth.salvarNomeEspaco('Real Clube');
    await _abrirPerfil(tester);

    expect(find.text('Meu perfil'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Meu espaço'), findsOneWidget);
    expect(find.text('Proprietário'), findsOneWidget);
    expect(find.text('Compartilhar perfil'), findsOneWidget);
    expect(find.text('Seu histórico de jogos'), findsOneWidget);
    expect(find.byKey(const Key('historico-vazio')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('perfil-jogos')),
        matching: find.text('00'),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextFormField>(_campo('perfil-email')).controller!.text,
      'proprietario@exemplo.com',
    );
    expect(
      tester.widget<TextFormField>(_campo('perfil-espaco')).controller!.text,
      'Real Clube',
    );
  });

  testWidgets('salva nome e telefone, valida e recarrega os dados', (
    tester,
  ) async {
    await _abrirPerfil(tester);

    // Campos obrigatórios.
    await _tocar(tester, find.byKey(const Key('salvar-perfil')));
    expect(find.byKey(const Key('perfil-salvo')), findsNothing);
    expect((await auth.carregarPerfil()).nomeCompleto, isEmpty);

    await tester.enterText(_campo('perfil-nome'), 'Marina Costa');
    await tester.enterText(_campo('perfil-telefone'), _telefone);
    await _tocar(tester, find.byKey(const Key('salvar-perfil')));

    expect(find.byKey(const Key('perfil-salvo')), findsOneWidget);
    final salvo = await auth.carregarPerfil();
    expect(salvo.nomeCompleto, 'Marina Costa');
    expect(salvo.telefone, _telefone);
    // A identidade acompanha o nome salvo.
    expect(find.text('Marina Costa'), findsWidgets);

    // Ao reabrir a tela, os dados salvos voltam.
    await tester.pump(const Duration(seconds: 6));
    await _abrirPerfil(tester);
    expect(
      tester.widget<TextFormField>(_campo('perfil-nome')).controller!.text,
      'Marina Costa',
    );
    expect(
      tester.widget<TextFormField>(_campo('perfil-telefone')).controller!.text,
      '(31) 97777-6666',
    );
  });

  testWidgets('valida o limite do nome do proprietário antes de salvar', (
    tester,
  ) async {
    await _abrirPerfil(tester);

    await tester.enterText(_campo('perfil-nome'), 'Maria ${'S' * 75}');
    await _tocar(tester, find.byKey(const Key('salvar-perfil')));

    expect(
      find.text('O nome pode ter no máximo 80 caracteres'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('perfil-salvo')), findsNothing);
    expect((await auth.carregarPerfil()).nomeCompleto, isEmpty);
  });

  testWidgets('salva o nome do espaço separado dos dados pessoais', (
    tester,
  ) async {
    await _abrirPerfil(tester);

    await tester.enterText(_campo('perfil-espaco'), 'Clube Novo');
    await _tocar(tester, find.byKey(const Key('salvar-espaco')));

    expect(find.byKey(const Key('espaco-salvo')), findsOneWidget);
    final perfil = await auth.carregarPerfil();
    expect(perfil.nomeEspaco, 'Clube Novo');
    expect(perfil.nomeCompleto, isEmpty);
    expect(auth.nomeEspaco, 'Clube Novo');
  });

  testWidgets('"Minhas quadras" abre o painel do proprietário', (tester) async {
    await _abrirPerfil(tester);
    await _tocar(tester, find.byKey(const Key('minhas-quadras')));
    expect(find.byKey(const Key('minhas-quadras')), findsNothing);
    expect(
      GoRouter.of(tester.element(find.byKey(const Key('logo'))))
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      '/proprietario/quadras',
    );
  });

  testWidgets('"Compartilhar perfil" copia só o link público', (tester) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (chamada) async {
        if (chamada.method == 'Clipboard.setData') {
          copiado = (chamada.arguments as Map)['text'] as String;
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
    await auth.salvarNomeEspaco('Real Clube');
    await _abrirPerfil(tester);
    await _tocar(tester, find.byKey(const Key('compartilhar-perfil')));

    expect(find.byKey(const Key('perfil-compartilhado')), findsOneWidget);
    expect(copiado, contains('Real Clube'));
    expect(copiado, contains('#/quadras'));
    expect(copiado, isNot(contains('proprietario@exemplo.com')));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('lista os jogos da conta, do mais recente ao mais antigo', (
    tester,
  ) async {
    await auth.salvarPerfil(nomeCompleto: 'Marina Costa', telefone: _telefone);
    final repositorio = AgendamentoRepositorio.atual;
    final quadra = (await tester.runAsync(
      () => repositorio.buscarQuadra('1'),
    ))!;
    final reservas = <Reserva>[];
    for (final dia in [3, 4]) {
      reservas.add(
        (await tester.runAsync(
          () => repositorio.agendar(
            horario: HorarioEscolhido(
              quadra: quadra,
              data: DateTime(2026, 12, dia),
              hora: 10,
            ),
            nome: 'Marina Costa',
            telefone: _telefone,
          ),
        ))!,
      );
    }
    await tester.runAsync(
      () => repositorio.entrarNoConvite(
        codigo: reservas[0].codigo,
        nome: 'Ana Lima',
        telefone: '31988880000',
      ),
    );

    await _abrirPerfil(tester);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('historico-vazio')), findsNothing);
    final recente = tester.getTopLeft(
      find.byKey(ValueKey('jogo-${reservas[1].id}')),
    );
    final antigo = tester.getTopLeft(
      find.byKey(ValueKey('jogo-${reservas[0].id}')),
    );
    // Mais recente primeiro (à esquerda, na mesma linha da grade).
    expect(recente.dx, lessThan(antigo.dx));
    expect(find.text('04/12/2026'), findsOneWidget);
    expect(find.text('1 amigo tenista participou'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('perfil-jogos')),
        matching: find.text('02'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('em tela estreita empilha os cartões sem estourar', (
    tester,
  ) async {
    await _abrirPerfil(tester, largura: 390);
    expect(tester.takeException(), isNull);
    final identidade = tester.getTopLeft(
      find.byKey(const Key('cartao-identidade')),
    );
    final dados = tester.getTopLeft(
      find.byKey(const Key('cartao-dados-pessoais')),
    );
    expect(dados.dy, greaterThan(identidade.dy));
    expect(dados.dx, identidade.dx);
  });
}

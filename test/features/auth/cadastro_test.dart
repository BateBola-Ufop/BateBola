import 'package:batebola/app/app.dart';
import 'package:batebola/features/agendamento/data/agendamento_supabase.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:batebola/features/auth/presentation/pages/cadastro_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrirCadastro(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).go('/proprietario/cadastro');
  await tester.pumpAndSettle();
}

Future<void> _preencher(
  WidgetTester tester, {
  String espaco = 'Clube Ouro Preto',
  String email = 'novo@batebola.test',
  String senha = 'senha123',
  String? confirmacao,
}) async {
  await tester.enterText(find.byKey(const Key('cadastro-espaco')), espaco);
  await tester.enterText(find.byKey(const Key('cadastro-email')), email);
  await tester.enterText(find.byKey(const Key('cadastro-senha')), senha);
  await tester.enterText(
    find.byKey(const Key('cadastro-confirmacao')),
    confirmacao ?? senha,
  );
  await tester.tap(find.byKey(const Key('cadastrar')));
  await tester.pumpAndSettle();
}

/// Simula o Supabase pedindo confirmação de e-mail.
class _AutenticacaoComConfirmacao extends AutenticacaoSimulada {
  @override
  Future<ResultadoCadastro> cadastrar({
    required String nomeEspaco,
    required String email,
    required String senha,
  }) async => ResultadoCadastro.confirmarEmail;
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    Autenticacao.atual = AutenticacaoSimulada();
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('T67: a tela de entrar leva ao cadastro sem pedir login', (
    tester,
  ) async {
    await _abrirCadastro(tester);
    final context = tester.element(find.byType(Scaffold).first);
    GoRouter.of(context).go('/proprietario/entrar');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('ir-para-cadastro')));
    await tester.pumpAndSettle();

    expect(find.text('Cadastrar meu espaço'), findsOneWidget);
  });

  testWidgets('T67: cadastro com sucesso entra direto no painel', (
    tester,
  ) async {
    await _abrirCadastro(tester);

    await _preencher(tester);

    expect(Autenticacao.atual.logado, isTrue);
    expect(find.byKey(const Key('avatar')), findsOneWidget);
    expect(Autenticacao.atual.nomeEspaco, isNotNull);
  });

  testWidgets('T67: valida os campos antes de enviar', (tester) async {
    await _abrirCadastro(tester);

    await _preencher(
      tester,
      espaco: '',
      email: 'sem-arroba',
      senha: '123',
      confirmacao: '456',
    );

    expect(find.text('Informe o nome do espaço'), findsOneWidget);
    expect(find.text('Informe um e-mail válido'), findsOneWidget);
    expect(
      find.text('A senha precisa ter pelo menos 6 caracteres'),
      findsOneWidget,
    );
    expect(find.text('As senhas não são iguais'), findsOneWidget);
    expect(Autenticacao.atual.logado, isFalse);
  });

  testWidgets('T67: e-mail já cadastrado mostra a mensagem', (tester) async {
    await Autenticacao.atual.cadastrar(
      nomeEspaco: 'Outro espaço',
      email: 'novo@batebola.test',
      senha: 'senha123',
    );
    await Autenticacao.atual.sair();
    await _abrirCadastro(tester);

    await _preencher(tester);

    expect(find.byKey(const Key('erro-cadastro')), findsOneWidget);
    expect(Autenticacao.atual.logado, isFalse);
  });

  testWidgets('T67: quando o Supabase pede confirmação, mostra o aviso', (
    tester,
  ) async {
    Autenticacao.atual = _AutenticacaoComConfirmacao();
    await _abrirCadastro(tester);

    await _preencher(tester);

    expect(find.byKey(const Key('confirme-email')), findsOneWidget);
    expect(find.textContaining('novo@batebola.test'), findsOneWidget);
  });

  group('T67: validadores', () {
    test('nome do espaço', () {
      expect(validarNomeEspaco('  '), 'Informe o nome do espaço');
      expect(validarNomeEspaco('A'), isNotNull);
      expect(validarNomeEspaco('A' * 81), isNotNull);
      expect(validarNomeEspaco('Clube'), isNull);
    });

    test('e-mail', () {
      expect(validarEmail('a@b'), isNotNull);
      expect(validarEmail('dona@clube.com.br'), isNull);
    });
  });

  group('T68: nome do espaço vindo do banco', () {
    test('lê o nome do espaço embutido', () {
      final quadra = quadraDaLinha({
        'id': 'q1',
        'nome': 'Quadra 1',
        'descricao': null,
        'ativa': true,
        'proprietarios': {'nome_espaco': ' Clube Ouro Preto '},
      });
      expect(quadra.nomeEspaco, 'Clube Ouro Preto');
    });

    test('sem espaço informado fica vazio', () {
      final quadra = quadraDaLinha({
        'id': 'q1',
        'nome': 'Quadra 1',
        'ativa': true,
        'proprietarios': null,
      });
      expect(quadra.nomeEspaco, isEmpty);
    });
  });
}

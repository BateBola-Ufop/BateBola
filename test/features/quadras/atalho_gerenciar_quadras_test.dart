import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:batebola/features/quadras/data/cadastro_de_quadras.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'preencher_endereco.dart';

const _atalho = Key('gerenciar-quadras-topo');

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _irPara(WidgetTester tester, String caminho) async {
  final context = tester.element(find.byKey(const Key('logo')));
  GoRouter.of(context).go(caminho);
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

String _caminho(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byKey(const Key('logo'))))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

/// Preenche o cadastro até a revisão.
Future<void> _prepararRevisao(WidgetTester tester) async {
  await _irPara(tester, '/proprietario/quadras/nova');
  await tester.enterText(find.byType(TextFormField).at(0), 'Primeira Quadra');
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> localização
  await preencherEndereco(tester);
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> fotos
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> horários
  await _tocar(tester, find.byKey(const ValueKey('dia-1')));
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> revisão
}

void main() {
  setUp(() {
    limparLocal();
    DadosSimulados.reiniciar();
    CadastroDeQuadras.atual = CadastroDeQuadras();
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('CA1: a rota abre a página "Gerenciar Quadras"', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/visao-geral');

    expect(find.text('Gerenciar Quadras'), findsWidgets);
    expect(find.text('Visão geral'), findsNothing);
  });

  testWidgets('CA2 e CA3: proprietário novo não vê o botão no cadastro, nem '
      'com rascunho, e passa a ver depois de publicar', (tester) async {
    DadosSimulados.quadras = [];
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);

    await _irPara(tester, '/proprietario/quadras');
    expect(find.byKey(_atalho), findsNothing);

    await _prepararRevisao(tester);
    expect(find.byKey(_atalho), findsNothing);

    // Salva como rascunho e retoma: o botão continua oculto.
    await _tocar(tester, find.byKey(const Key('voltar-etapa')));
    await _tocar(tester, find.byKey(const Key('salvar-e-sair')));
    expect(find.byKey(_atalho), findsNothing);
    await _irPara(tester, '/proprietario/quadras/nova');
    expect(find.byKey(_atalho), findsNothing);
    await _tocar(tester, find.byKey(const Key('continuar')));

    // Concluído o cadastro, o botão aparece na mesma sessão.
    await _tocar(tester, find.byKey(const Key('publicar')));
    expect(find.byKey(_atalho), findsOneWidget);

    await _tocar(tester, find.byKey(_atalho));
    expect(_caminho(tester), '/proprietario/visao-geral');
    expect(find.text('Gerenciar Quadras'), findsWidgets);
  });

  testWidgets('CA4: proprietário com quadra vê o botão ao entrar', (
    tester,
  ) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    expect(find.byKey(_atalho), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_atalho),
        matching: find.text('Gerenciar Quadras'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('CA4: visitante não vê o botão', (tester) async {
    await _abrirApp(tester);

    expect(find.byKey(_atalho), findsNothing);
  });

  testWidgets('o botão some ao sair da conta', (tester) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');
    expect(find.byKey(_atalho), findsOneWidget);

    await Autenticacao.atual.sair();
    await tester.pumpAndSettle();
    expect(find.byKey(_atalho), findsNothing);
  });

  testWidgets('o menu do avatar destaca só o item da página aberta', (
    tester,
  ) async {
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
    await _abrirApp(tester);

    Future<void> conferir(String caminho, int destacado) async {
      await _irPara(tester, caminho);
      await _tocar(tester, find.byKey(const Key('avatar')));
      final itens = [
        find.byKey(const Key('perfil-avatar')),
        find.byKey(const ValueKey('menu:/proprietario/quadras')),
        find.byKey(const ValueKey('menu:/proprietario/agendamentos')),
        find.byKey(const ValueKey('menu:/proprietario/relatorios')),
        find.byKey(const ValueKey('menu:/proprietario/visao-geral')),
      ];
      for (var i = 0; i < itens.length; i++) {
        final item = itens[i];
        expect(
          find.descendant(of: item, matching: find.byType(Text)),
          findsOneWidget,
        );
        expect(
          tester.widget(item) is FilledButton,
          i == destacado,
          reason: caminho,
        );
      }
      await _tocar(tester, find.byKey(const Key('avatar')));
    }

    await conferir('/proprietario/visao-geral', 4);
    await conferir('/proprietario/relatorios', 3);
    await conferir('/perfil', 0);
  });
}

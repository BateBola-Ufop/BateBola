import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/armazenamento/armazenamento_local.dart';
import 'package:batebola/core/utils/data_hora.dart';
import 'package:batebola/core/utils/datas.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:batebola/features/quadras/presentation/widgets/campos_endereco.dart';
import 'package:batebola/features/quadras/presentation/widgets/editor_janelas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'preencher_endereco.dart';

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

// Os testes do painel já começam com o proprietário logado.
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

/// Anúncio: preenche o nome e passa pelas etapas até a revisão, ligando os
/// [dias] na etapa de funcionamento.
Future<void> _anunciar(
  WidgetTester tester, {
  required String nome,
  List<int> dias = const [],
}) async {
  await _irPara(tester, '/proprietario/quadras/nova');
  await tester.enterText(find.byType(TextFormField).at(0), nome);
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> localização
  await preencherEndereco(tester);
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> fotos
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> horários
  for (final dia in dias) {
    await _tocar(tester, find.byKey(ValueKey('dia-$dia')));
  }
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> revisão
}

void main() {
  setUp(() {
    // O rascunho do anúncio fica no armazenamento local.
    limparLocal();
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
  });

  testWidgets('T20: Minhas quadras lista todas as quadras, com a situação', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    expect(find.text('Minhas quadras'), findsOneWidget);
    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Quadra 3'), findsOneWidget);
    expect(find.text('Quadra 4'), findsOneWidget);
    expect(find.text('Publicada'), findsNWidgets(2));
    expect(find.text('Desativada'), findsOneWidget);
    expect(find.text('2 quadras publicadas · 1 desativada'), findsOneWidget);
    expect(find.text('Horários'), findsNothing);
  });

  testWidgets('sem quadras, convida a anunciar a primeira', (tester) async {
    DadosSimulados.quadras.clear();
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    expect(find.text('Você ainda não anunciou uma quadra'), findsOneWidget);
    await _tocar(tester, find.byKey(const ValueKey('nova-quadra')));
    expect(find.text('Vamos conhecer sua quadra'), findsOneWidget);
  });

  testWidgets('CA4: o breadcrumb acompanha a etapa ao avançar e voltar', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    String atual() =>
        tester.widget<Text>(find.byKey(const Key('breadcrumb-atual'))).data!;
    expect(find.text('Anunciar quadra'), findsOneWidget);
    expect(find.text('›'), findsOneWidget);
    expect(atual(), 'Sua quadra');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
    await _tocar(tester, find.byKey(const Key('continuar')));
    expect(atual(), 'Localização');
    await preencherEndereco(tester);
    await _tocar(tester, find.byKey(const Key('continuar')));
    expect(atual(), 'Fotos');
    await _tocar(tester, find.byKey(const Key('continuar')));
    expect(atual(), 'Funcionamento');
    await _tocar(tester, find.byKey(const Key('continuar')));
    expect(atual(), 'Revisão');

    await _tocar(tester, find.byKey(const Key('voltar-etapa')));
    expect(atual(), 'Funcionamento');

    // "Anunciar quadra" volta para a primeira etapa, com o nome preenchido.
    await _tocar(tester, find.byKey(const ValueKey('breadcrumb-0')));
    expect(atual(), 'Sua quadra');
    expect(find.text('Quadra Nova'), findsOneWidget);

    // Voltar na primeira etapa leva a Minhas quadras (não à tela removida).
    await _tocar(tester, find.byKey(const Key('voltar-etapa')));
    expect(find.text('Minhas quadras'), findsWidgets);
  });

  testWidgets('menu do avatar leva às telas do proprietário', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    // Figma "Minha conta": Meu perfil, os links da área, Fale conosco e Sair,
    // sem o convite "Tem uma quadra de tênis?".
    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(find.text('Sair da conta'), findsOneWidget);
    expect(find.text('Tem uma quadra de tênis?'), findsNothing);
    for (final rotulo in [
      'Minhas quadras',
      'Agendamentos',
      'Relatórios',
      'Gerenciar Quadras',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const Key('menu-avatar')),
          matching: find.text(rotulo),
        ),
        findsOneWidget,
      );
    }
    await _tocar(
      tester,
      find.byKey(const ValueKey('menu:/proprietario/relatorios')),
    );
    expect(find.text('Relatório de locações'), findsOneWidget);

    // "Meu perfil" abre a tela de perfil, só com os dados da conta.
    await _tocar(tester, find.byKey(const Key('avatar')));
    await _tocar(tester, find.byKey(const Key('perfil-avatar')));
    expect(find.text('Editar perfil'), findsOneWidget);
    expect(find.byKey(const Key('perfil-email')), findsOneWidget);
    expect(find.text('proprietario@exemplo.com'), findsWidgets);
    expect(find.byKey(const Key('titulo-historico')), findsNothing);
  });

  testWidgets('T21: o anúncio não passa da primeira etapa sem nome', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await _tocar(tester, find.byKey(const Key('continuar')));

    expect(find.text('Informe o nome da quadra'), findsOneWidget);
    expect(find.text('Falta uma informação'), findsOneWidget);
    expect(find.text('ETAPA 1 DE 5'), findsOneWidget);
  });

  testWidgets('T21: recusa publicar quadra com nome repetido', (tester) async {
    await _abrirApp(tester);
    await _anunciar(tester, nome: ' quadra 1 ');

    await _tocar(tester, find.byKey(const Key('publicar')));

    // Volta para a etapa do nome, com o erro no campo.
    expect(find.text('ETAPA 1 DE 5'), findsOneWidget);
    expect(find.text('Já existe uma quadra com esse nome'), findsOneWidget);
    expect(DadosSimulados.todasQuadras(), hasLength(3));
  });

  testWidgets('T21: editar sem trocar o nome não acusa nome repetido', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    expect(find.text('Horários de funcionamento'), findsOneWidget);
    expect(find.byKey(const Key('bloquear-data')), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('salvar')));

    expect(find.text('Já existe uma quadra com esse nome'), findsNothing);
    expect(find.text('Alterações salvas'), findsOneWidget);
  });

  testWidgets('T21: editar quadra muda a descrição que o cliente vê', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Nova descrição da Quadra 1',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tocar(tester, find.byKey(const Key('salvar')));

    // Editar não mexe nos horários.
    expect(DadosSimulados.quadraPorId('1')!.janelas, isNotEmpty);

    await _irPara(tester, '/quadras');
    expect(find.text('Nova descrição da Quadra 1'), findsOneWidget);
  });

  testWidgets('T22: desativar pede confirmação, some para o cliente e fica '
      'no painel', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    // "Manter publicada" não muda nada.
    await _tocar(
      tester,
      find.byKey(const ValueKey('alterar-situacao-quadra-1')),
    );
    expect(find.text('Desativar esta quadra?'), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('manter-publicada')));
    expect(DadosSimulados.quadraPorId('1')!.ativa, isTrue);

    await _tocar(
      tester,
      find.byKey(const ValueKey('alterar-situacao-quadra-1')),
    );
    await _tocar(tester, find.byKey(const Key('confirmar-desativar')));
    expect(find.text('Quadra desativada'), findsOneWidget);

    // Continua no painel, agora desativada.
    await _tocar(tester, find.byKey(const Key('ver-minhas-quadras')));
    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('Desativada'), findsNWidgets(2));

    // Some da lista do cliente.
    await _irPara(tester, '/quadras');
    expect(find.text('Quadra 1'), findsNothing);

    // Ativar devolve a quadra para o cliente, sem confirmação.
    await _irPara(tester, '/proprietario/quadras');
    await _tocar(
      tester,
      find.byKey(const ValueKey('alterar-situacao-quadra-1')),
    );
    expect(DadosSimulados.quadraPorId('1')!.ativa, isTrue);

    await _irPara(tester, '/quadras');
    expect(find.text('Quadra 1'), findsOneWidget);
  });

  testWidgets('remover quadra pede confirmação e preserva agendamentos', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    await tester.tap(find.byKey(const ValueKey('remover-quadra-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('agendamentos futuros'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Quadra 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remover-quadra-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirmar-remocao-quadra')));
    await tester.pumpAndSettle();

    expect(find.text('Quadra 1'), findsNothing);
    expect(
      DadosSimulados.todasAsReservas().any(
        (reserva) => reserva.horario.quadra.id == '1',
      ),
      isTrue,
    );
  });

  group('etapa Funcionamento (checkboxes)', () {
    bool marcado(WidgetTester tester, int dia) =>
        tester.widget<Checkbox>(find.byKey(ValueKey('dia-$dia'))).value!;
    bool todos(WidgetTester tester) => tester
        .widget<Checkbox>(
          find.descendant(
            of: find.byKey(const Key('todos-os-dias')),
            matching: find.byType(Checkbox),
          ),
        )
        .value!;
    bool editavel(WidgetTester tester, String campo, int dia) =>
        tester
            .widget<DropdownButtonFormField<int>>(
              find.byKey(ValueKey('$campo-$dia')),
            )
            .onChanged !=
        null;

    /// Abre a etapa 4 de um anúncio novo.
    Future<void> abrirFuncionamento(WidgetTester tester) async {
      await _irPara(tester, '/proprietario/quadras/nova');
      await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
      await _tocar(tester, find.byKey(const Key('continuar')));
      await preencherEndereco(tester);
      await _tocar(tester, find.byKey(const Key('continuar')));
      await _tocar(tester, find.byKey(const Key('continuar')));
      expect(find.text('ETAPA 4 DE 5'), findsOneWidget);
    }

    Future<void> escolherHora(
      WidgetTester tester,
      String campo,
      int dia,
      String hora,
    ) async {
      await _tocar(tester, find.byKey(ValueKey('$campo-$dia')));
      await tester.tap(find.text(hora).last);
      await tester.pumpAndSettle();
    }

    testWidgets('CA1: cada dia marca e desmarca, e os horários acompanham', (
      tester,
    ) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);

      // Começa com segunda a sábado desmarcados e os horários visíveis,
      // desabilitados; domingo fica no bloco "Domingo · fechado".
      for (final dia in [1, 2, 3, 4, 5, 6]) {
        expect(marcado(tester, dia), isFalse);
        expect(editavel(tester, 'inicio', dia), isFalse);
        expect(editavel(tester, 'fim', dia), isFalse);
      }
      expect(find.byKey(const ValueKey('dia-0')), findsNothing);
      expect(find.text('Domingo · fechado'), findsOneWidget);

      await _tocar(tester, find.byKey(const ValueKey('dia-2')));
      expect(marcado(tester, 2), isTrue);
      expect(editavel(tester, 'inicio', 2), isTrue);
      expect(editavel(tester, 'fim', 2), isTrue);
      expect(editavel(tester, 'inicio', 3), isFalse);

      await _tocar(tester, find.byKey(const ValueKey('dia-2')));
      expect(marcado(tester, 2), isFalse);
      expect(editavel(tester, 'inicio', 2), isFalse);
    });

    testWidgets('CA2: "Selecionar todos os dias" marca e desmarca de uma vez', (
      tester,
    ) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);
      expect(find.text('Selecionar todos os dias'), findsOneWidget);
      expect(todos(tester), isFalse);

      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      expect(todos(tester), isTrue);
      for (final dia in [1, 2, 3, 4, 5, 6]) {
        expect(marcado(tester, dia), isTrue);
      }
      // O domingo fechado fica fora da seleção em grupo.
      expect(find.text('Domingo · fechado'), findsOneWidget);

      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      expect(todos(tester), isFalse);
      for (final dia in [1, 2, 3, 4, 5, 6]) {
        expect(marcado(tester, dia), isFalse);
      }
    });

    testWidgets('CA3: desmarcar um dia desmarca o "todos" e mantém os outros', (
      tester,
    ) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);

      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      await _tocar(tester, find.byKey(const ValueKey('dia-3')));
      expect(todos(tester), isFalse);
      expect(marcado(tester, 3), isFalse);
      for (final dia in [1, 2, 4, 5, 6]) {
        expect(marcado(tester, dia), isTrue);
      }

      // Marcar de novo o único que faltava volta a marcar o "todos".
      await _tocar(tester, find.byKey(const ValueKey('dia-3')));
      expect(todos(tester), isTrue);
    });

    testWidgets('a seleção em grupo não mexe nos horários de cada dia', (
      tester,
    ) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);

      await _tocar(tester, find.byKey(const ValueKey('dia-2')));
      await escolherHora(tester, 'inicio', 2, '09:00');
      await escolherHora(tester, 'fim', 2, '20:00');

      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      await _tocar(tester, find.byKey(const ValueKey('dia-2')));
      await _tocar(tester, find.byKey(const ValueKey('dia-5')));
      await _tocar(tester, find.byKey(const Key('continuar')));

      expect(
        find.text('Terça · 09h às 20h; sexta · 08h às 18h'),
        findsOneWidget,
      );
    });

    testWidgets('"Abrir também aos domingos" põe o domingo na lista', (
      tester,
    ) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);

      await _tocar(tester, find.byKey(const Key('abrir-domingo')));
      expect(find.text('Domingo · fechado'), findsNothing);
      expect(marcado(tester, 0), isTrue);

      // Agora o domingo entra na seleção em grupo; desmarcado, continua na
      // lista.
      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      expect(todos(tester), isTrue);
      await _tocar(tester, find.byKey(const Key('todos-os-dias')));
      expect(marcado(tester, 0), isFalse);
      expect(find.byKey(const ValueKey('dia-0')), findsOneWidget);
    });

    testWidgets('CA4: a revisão mostra os dias e "Salvar e sair" guarda o '
        'rascunho', (tester) async {
      await _abrirApp(tester);
      await abrirFuncionamento(tester);

      await _tocar(tester, find.byKey(const ValueKey('dia-2')));
      await _tocar(tester, find.byKey(const ValueKey('dia-5')));
      await escolherHora(tester, 'fim', 5, '22:00');
      await _tocar(tester, find.byKey(const Key('continuar')));
      expect(
        find.text('Terça · 08h às 18h; sexta · 08h às 22h'),
        findsOneWidget,
      );

      await _tocar(tester, find.byKey(const Key('voltar-etapa')));
      await _tocar(tester, find.byKey(const Key('salvar-e-sair')));
      expect(find.text('Rascunho salvo'), findsOneWidget);
      expect(
        GoRouter.of(tester.element(find.byKey(const Key('logo'))))
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        '/proprietario/quadras',
      );

      // Reabrir o cadastro volta à etapa 4 com as mesmas escolhas.
      await _irPara(tester, '/proprietario/quadras/nova');
      expect(find.text('ETAPA 4 DE 5'), findsOneWidget);
      expect(marcado(tester, 2), isTrue);
      expect(marcado(tester, 5), isTrue);
      expect(marcado(tester, 1), isFalse);
      expect(find.text('22:00'), findsOneWidget);
      await _tocar(tester, find.byKey(const Key('continuar')));
      expect(find.text('Quadra Nova'), findsWidgets);
      expect(
        find.text('Terça · 08h às 18h; sexta · 08h às 22h'),
        findsOneWidget,
      );

      // Publicada, o rascunho some.
      await _tocar(tester, find.byKey(const Key('publicar')));
      await _irPara(tester, '/proprietario/quadras/nova');
      expect(find.text('ETAPA 1 DE 5'), findsOneWidget);
    });

    testWidgets('editar: a Quadra 1 mostra os dias abertos marcados', (
      tester,
    ) async {
      await _abrirApp(tester);
      await _irPara(tester, '/proprietario/quadras/1/editar');

      // Segunda a sábado abertos; domingo fechado, no bloco à parte.
      for (final dia in [1, 2, 3, 4, 5, 6]) {
        expect(marcado(tester, dia), isTrue);
      }
      expect(todos(tester), isTrue);
      expect(find.text('Domingo · fechado'), findsOneWidget);

      await _tocar(tester, find.byKey(const ValueKey('dia-6')));
      await _tocar(tester, find.byKey(const Key('salvar')));
      expect(find.text('Alterações salvas'), findsOneWidget);
      expect(DadosSimulados.quadraPorId('1')!.janelas, hasLength(5));
    });
  });

  testWidgets('proprietário bloqueia e libera uma data sem apagar reservas', (
    tester,
  ) async {
    final hoje = hojeEmBrasilia();
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    // O calendário abre embaixo do botão; tocar no dia já escolhe.
    await _tocar(tester, find.byKey(const Key('bloquear-data')));
    expect(find.byKey(const Key('calendario')), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('calendario-dia:${Datas.iso(hoje)}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-bloqueio-data')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey('data-bloqueada:${Datas.iso(hoje)}')),
      findsOneWidget,
    );
    expect(
      DadosSimulados.todasAsReservas().where(
        (reserva) => reserva.horario.quadra.id == '1',
      ),
      isNotEmpty,
    );

    await _tocar(
      tester,
      find.byKey(ValueKey('liberar-data:${Datas.iso(hoje)}')),
    );
    await tester.tap(
      find.byKey(ValueKey('confirmar-liberacao-data:${Datas.iso(hoje)}')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey('data-bloqueada:${Datas.iso(hoje)}')),
      findsNothing,
    );
    expect(DadosSimulados.dataBloqueada('1', hoje), isFalse);
  });

  testWidgets('a etapa "Localização" segue o Figma e guarda o endereço', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
    await _tocar(tester, find.byKey(const Key('continuar')));

    expect(find.text('ETAPA 2 DE 5'), findsOneWidget);
    expect(find.text('Onde a quadra fica?'), findsOneWidget);
    expect(find.text('Facilite a chegada'), findsOneWidget);
    // Na ordem do Figma: CEP ao lado de Cidade, Estado ao lado de Bairro e
    // Rua ao lado de Número.
    double topo(String chave) => tester.getTopLeft(find.byKey(Key(chave))).dy;
    expect(topo('campo-cep'), topo('campo-cidade'));
    expect(topo('campo-estado'), greaterThan(topo('campo-cep')));
    expect(topo('campo-rua'), greaterThan(topo('campo-estado')));
    expect(topo('campo-numero'), topo('campo-rua'));
    expect(topo('campo-complemento'), greaterThan(topo('campo-rua')));

    // Sem endereço, não passa da etapa.
    await _tocar(tester, find.byKey(const Key('continuar')));
    expect(find.text('ETAPA 2 DE 5'), findsOneWidget);
    expect(find.byKey(const Key('falta-endereco')), findsOneWidget);
    expect(find.text('Informe o CEP'), findsOneWidget);
    expect(find.text('Selecione o estado'), findsOneWidget);

    await preencherEndereco(tester);
    // O CEP ganha o traço enquanto a pessoa digita.
    expect(find.text('35420-000'), findsOneWidget);
    await tester.enterText(
      campoDe('campo-complemento'),
      'Portão azul ao lado da praça',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await _tocar(tester, find.byKey(const Key('continuar')));
    }

    expect(
      find.text(
        'Rua Direita, 45 - Portão azul ao lado da praça · Centro, '
        'Mariana - MG, CEP 35420-000',
      ),
      findsOneWidget,
    );
    await _tocar(tester, find.byKey(const Key('publicar')));

    final quadra = DadosSimulados.todasQuadras().firstWhere(
      (q) => q.nome == 'Quadra Nova',
    );
    expect(quadra.endereco.paraBanco(), {
      'rua': 'Rua Direita',
      'numero': '45',
      'complemento': 'Portão azul ao lado da praça',
      'bairro': 'Centro',
      'cidade': 'Mariana',
      'uf': 'MG',
      'cep': '35420000',
    });
  });

  testWidgets('editar mostra o endereço e troca a cidade e o estado', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    expect(find.byKey(const Key('titulo-localizacao')), findsOneWidget);
    expect(find.text('35400-000'), findsOneWidget);
    expect(find.text('Minas Gerais'), findsOneWidget);
    await tester.enterText(campoDe('campo-cidade'), 'Paraty');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await escolherEstado(tester, 'Rio de Janeiro');
    await _tocar(tester, find.byKey(const Key('salvar')));
    expect(find.text('Alterações salvas'), findsOneWidget);

    final quadra = DadosSimulados.quadraPorId('1')!;
    expect((quadra.cidade, quadra.uf), ('Paraty', 'RJ'));
    expect(quadra.endereco.rua, 'Rua das Quadras');
  });

  test('busca por local ignora acentos, maiúsculas e aceita o estado', () {
    const quadra = Quadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: '',
      endereco: Endereco(cidade: 'João Monlevade', uf: 'MG'),
    );
    expect(quadra.localidade, 'João Monlevade - MG');
    expect(quadra.ficaEm(''), isTrue);
    expect(quadra.ficaEm('joao monlevade'), isTrue);
    expect(quadra.ficaEm('João Monlevade, MG'), isTrue);
    expect(quadra.ficaEm('mg'), isTrue);
    expect(quadra.ficaEm('minas gerais'), isTrue);
    expect(quadra.ficaEm('Ouro Preto'), isFalse);
    // Sem cidade cadastrada, só aparece quando a busca por local está vazia.
    const semLocal = Quadra(id: '2', nome: 'Quadra 2', descricao: '');
    expect(semLocal.localidade, '');
    expect(semLocal.ficaEm(''), isTrue);
    expect(semLocal.ficaEm('MG'), isFalse);
  });

  test('endereço: validações e formato do banco', () {
    expect(validarCep(''), 'Informe o CEP');
    expect(validarCep('35930-06'), 'CEP inválido');
    expect(validarCep('35930-060'), isNull);
    expect(validarComplemento(''), isNull);
    expect(validarComplemento('A' * 61), isNotNull);
    expect(
      obrigatorio('Informe a cidade', maximo: 80)(' '),
      'Informe a cidade',
    );
    expect(obrigatorio('x', maximo: 80)('A' * 81), 'Use até 80 caracteres');

    const endereco = Endereco(cidade: ' Mariana ', uf: 'mg', cep: '35420-000');
    expect(endereco.paraBanco(), {
      'rua': null,
      'numero': null,
      'complemento': null,
      'bairro': null,
      'cidade': 'Mariana',
      'uf': 'MG',
      'cep': '35420000',
    });
    expect(endereco.nomeEstado, 'Minas Gerais');
    expect(const Endereco().vazio, isTrue);
  });

  test('horário que fecha antes de abrir é recusado', () {
    final janelas = List<(int, int)?>.filled(7, null);
    janelas[1] = (8, 18);
    expect(validarJanelas(janelas), isNull);

    janelas[3] = (18, 8);
    expect(
      validarJanelas(janelas),
      'Quarta-feira: o fechamento deve ser depois da abertura.',
    );
  });

  test('resumo do funcionamento junta dias seguidos com o mesmo horário', () {
    final janelas = List<(int, int)?>.filled(7, null);
    for (var dia = 1; dia <= 5; dia++) {
      janelas[dia] = (8, 18);
    }
    janelas[6] = (8, 12);
    expect(
      resumoFuncionamento(janelas),
      'Segunda a sexta · 08h às 18h; sábado · 08h às 12h',
    );
    expect(
      resumoFuncionamento(List.filled(7, null)),
      'Sem horários de funcionamento',
    );
  });

  testWidgets(
    'CT07: quadra anunciada com horários aparece para o cliente e só os '
    'horários dentro do período podem ser reservados',
    (tester) async {
      // Data fixa antes da segunda usada abaixo, para os horários não
      // contarem como já passados.
      DadosSimulados.agora = () => DateTime(2026, 11, 22, 7);

      await _abrirApp(tester);
      // Liga segunda a sexta (dias 1 a 5); domingo e sábado ficam fechados.
      // O padrão ao ligar um dia é 08:00 às 18:00.
      await _anunciar(tester, nome: 'Quadra Nova', dias: [1, 2, 3, 4, 5]);

      expect(find.text('Tudo pronto para anunciar?'), findsOneWidget);
      expect(find.text('Segunda a sexta · 08h às 18h'), findsOneWidget);
      await _tocar(tester, find.byKey(const Key('publicar')));

      expect(find.text('Sua quadra já está no BateBola!'), findsOneWidget);
      final quadra = DadosSimulados.todasQuadras().firstWhere(
        (q) => q.nome == 'Quadra Nova',
      );
      expect(quadra.ativa, isTrue);

      // Volta ao painel e a quadra nova já aparece.
      await _tocar(tester, find.byKey(const Key('ver-minhas-quadras')));
      expect(find.text('Quadra Nova'), findsOneWidget);

      await _irPara(tester, '/quadras');
      expect(find.text('Quadra Nova'), findsOneWidget);

      // Segunda-feira (23/11/2026): dentro do período, 10h está livre e
      // 19h não é nem oferecido (fora do período).
      final segunda = DateTime(2026, 11, 23);
      final livresSegunda = DadosSimulados.horariosLivres(quadra, segunda);
      expect(livresSegunda, contains(10));
      expect(livresSegunda, isNot(contains(19)));

      // Domingo (22/11/2026): sem janela cadastrada, não sobra horário.
      final domingo = DateTime(2026, 11, 22);
      expect(DadosSimulados.horariosLivres(quadra, domingo), isEmpty);
    },
  );
}

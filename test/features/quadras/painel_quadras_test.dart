import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/data_hora.dart';
import 'package:batebola/core/utils/datas.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:batebola/features/quadras/presentation/widgets/campos_localizacao.dart';
import 'package:batebola/features/quadras/presentation/widgets/editor_janelas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

Finder campo(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

Future<void> _preencherEnderecoMinimo(WidgetTester tester) async {
  await tester.enterText(campo('campo-rua'), 'Rua de Teste');
  await tester.enterText(campo('campo-numero'), '10');
  await tester.enterText(campo('campo-complemento'), 'Sala 1');
  await tester.enterText(campo('campo-bairro'), 'Centro');
  await tester.enterText(campo('campo-cidade'), 'Mariana');
  await tester.enterText(campo('campo-uf'), 'MG');
  await tester.enterText(campo('campo-cep'), '35400000');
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
  await _preencherEnderecoMinimo(tester);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> fotos
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> horários
  for (final dia in dias) {
    await _tocar(tester, find.byKey(ValueKey('dia-$dia')));
  }
  await _tocar(tester, find.byKey(const Key('continuar'))); // -> revisão
}

void main() {
  setUp(() {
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
    expect(find.text('Sua quadra. Mais jogos.'), findsOneWidget);

    await _tocar(tester, find.byKey(const Key('comecar-anuncio')));
    expect(find.text('Vamos conhecer sua quadra'), findsOneWidget);
  });

  testWidgets('menu do avatar leva às telas do proprietário', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras');

    await _tocar(tester, find.byKey(const Key('avatar')));
    expect(find.text('Minhas quadras'), findsWidgets);
    expect(find.text('Sair da conta'), findsOneWidget);
    // Itens do Figma sem tela no app ficam de fora.
    expect(find.text('Meus jogos'), findsNothing);

    await _tocar(tester, find.text('Relatórios'));
    expect(find.text('Relatório de locações'), findsOneWidget);
  });

  testWidgets('T21: o anúncio não passa da primeira etapa sem nome', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await _tocar(tester, find.byKey(const Key('continuar')));

    expect(find.text('Informe o nome da quadra'), findsOneWidget);
    expect(find.text('Falta uma informação'), findsOneWidget);
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
  });

  testWidgets('T21: recusa publicar quadra com nome repetido', (tester) async {
    await _abrirApp(tester);
    await _anunciar(tester, nome: ' quadra 1 ');

    await _tocar(tester, find.byKey(const Key('publicar')));

    // Volta para a etapa do nome, com o erro no campo.
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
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

  testWidgets('"Todos os dias" abre a semana inteira de uma vez e fecha de '
      'novo', (tester) async {
    await _abrirApp(tester);
    await _anunciar(tester, nome: 'Quadra Nova');
    await _tocar(tester, find.byKey(const Key('voltar-etapa')));

    await _tocar(tester, find.byKey(const Key('todos-os-dias')));
    for (var dia = 0; dia < 7; dia++) {
      expect(
        tester.widget<Switch>(find.byKey(ValueKey('dia-$dia'))).value,
        isTrue,
      );
    }

    await _tocar(tester, find.byKey(const Key('todos-os-dias')));
    for (var dia = 0; dia < 7; dia++) {
      expect(
        tester.widget<Switch>(find.byKey(ValueKey('dia-$dia'))).value,
        isFalse,
      );
    }
  });

  testWidgets('"Usar ... em todos os dias abertos" copia o horário do primeiro '
      'dia aberto', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    // Quadra 1: segunda a sexta 8h–18h e sábado 8h–12h. O atalho usa o
    // horário de segunda (o primeiro dia aberto) também no sábado.
    expect(find.text('Usar 08:00–18:00 em todos os dias abertos'), findsOne);
    await _tocar(tester, find.byKey(const Key('repetir-horario')));
    await _tocar(tester, find.byKey(const Key('salvar')));

    expect(find.text('Alterações salvas'), findsOneWidget);
    final janelas = DadosSimulados.quadraPorId('1')!.janelas;
    expect(janelas, hasLength(6));
    for (final janela in janelas) {
      expect((janela.horaInicio, janela.horaFim), (8, 18));
    }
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

  testWidgets('a cidade e a UF do anúncio aparecem na revisão e na quadra', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
    await _preencherEnderecoMinimo(tester);
    await tester.enterText(campo('campo-cidade'), 'Mariana');
    // A UF aceita só letras e vira maiúscula.
    await tester.enterText(campo('campo-uf'), 'mg');
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('campo-uf')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'MG',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await _tocar(tester, find.byKey(const Key('continuar')));
    }

    expect(find.text('Mariana - MG'), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('publicar')));

    final quadra = DadosSimulados.todasQuadras().firstWhere(
      (q) => q.nome == 'Quadra Nova',
    );
    expect((quadra.cidade, quadra.uf), ('Mariana', 'MG'));
  });

  testWidgets('endereço obrigatório no anúncio exibe asteriscos e valida', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    final rotuloRua = tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const Key('campo-rua')),
            matching: find.byType(Text),
          )
          .first,
    );
    expect(rotuloRua.textSpan!.toPlainText(), 'Rua *');

    final rotuloComplemento = tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const Key('campo-complemento')),
            matching: find.byType(Text),
          )
          .first,
    );
    expect(rotuloComplemento.textSpan!.toPlainText(), 'Complemento');

    await _tocar(tester, find.byKey(const Key('continuar')));

    expect(find.text('Informe a rua'), findsOneWidget);
    expect(find.text('Informe o número'), findsOneWidget);
    expect(find.text('Informe o complemento'), findsNothing);
    expect(find.text('Informe o bairro'), findsOneWidget);
    expect(find.text('Informe a cidade'), findsOneWidget);
    expect(find.text('Informe a UF'), findsOneWidget);
    expect(find.text('Informe o CEP'), findsOneWidget);
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
  });

  testWidgets('anúncio e edição salvam o endereço completo da quadra', (
    tester,
  ) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Endereço');
    await tester.enterText(campo('campo-rua'), 'Rua das Flores');
    await tester.enterText(campo('campo-numero'), '123');
    await tester.enterText(campo('campo-complemento'), 'Fundos');
    await tester.enterText(campo('campo-bairro'), 'Centro');
    await tester.enterText(campo('campo-cidade'), 'Mariana');
    await tester.enterText(campo('campo-uf'), 'mg');
    await tester.enterText(campo('campo-cep'), '35400-000');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(campo('campo-cep')).controller!.text,
      '35400000',
    );
    for (var i = 0; i < 3; i++) {
      await _tocar(tester, find.byKey(const Key('continuar')));
    }

    expect(find.text('Mariana - MG'), findsOneWidget);
    expect(
      find.text('Rua das Flores, nº 123, Fundos, Centro, CEP 35400000'),
      findsOneWidget,
    );
    await _tocar(tester, find.byKey(const Key('publicar')));

    var quadra = DadosSimulados.todasQuadras().firstWhere(
      (q) => q.nome == 'Quadra Endereço',
    );
    expect(
      (
        quadra.rua,
        quadra.numero,
        quadra.complemento,
        quadra.bairro,
        quadra.cidade,
        quadra.uf,
        quadra.cep,
      ),
      (
        'Rua das Flores',
        '123',
        'Fundos',
        'Centro',
        'Mariana',
        'MG',
        '35400000',
      ),
    );

    await _irPara(tester, '/proprietario/quadras/${quadra.id}/editar');
    expect(
      tester.widget<TextFormField>(campo('campo-rua')).controller!.text,
      'Rua das Flores',
    );
    expect(
      tester.widget<TextFormField>(campo('campo-cep')).controller!.text,
      '35400000',
    );
    await tester.enterText(campo('campo-rua'), 'Rua Nova');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tocar(tester, find.byKey(const Key('salvar')));

    quadra = DadosSimulados.quadraPorId(quadra.id)!;
    expect(quadra.rua, 'Rua Nova');
    expect(quadra.numero, '123');
    expect(quadra.cep, '35400000');
  });

  testWidgets('UF inválida não deixa sair da primeira etapa', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
    await tester.enterText(campo('campo-uf'), 'XX');
    await _tocar(tester, find.byKey(const Key('continuar')));

    expect(find.text('UF inválida'), findsOneWidget);
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
  });

  testWidgets('editar troca a cidade da quadra', (tester) async {
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    expect(find.text('Ouro Preto'), findsOneWidget);
    await tester.enterText(campo('campo-cidade'), 'Itabirito');
    // Tira o foco do campo, que senão puxa a rolagem de volta para ele.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tocar(tester, find.byKey(const Key('salvar')));
    expect(find.text('Alterações salvas'), findsOneWidget);

    final quadra = DadosSimulados.quadraPorId('1')!;
    expect((quadra.cidade, quadra.uf), ('Itabirito', 'MG'));
  });

  test('busca por local ignora acentos, maiúsculas e a vírgula', () {
    const quadra = Quadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: '',
      cidade: 'João Monlevade',
      uf: 'MG',
    );
    expect(quadra.localidade, 'João Monlevade - MG');
    expect(quadra.ficaEm(''), isTrue);
    expect(quadra.ficaEm('joao monlevade'), isTrue);
    expect(quadra.ficaEm('João Monlevade, MG'), isTrue);
    expect(quadra.ficaEm('mg'), isTrue);
    expect(quadra.ficaEm('Ouro Preto'), isFalse);
    // Sem cidade cadastrada, só aparece quando a busca por local está vazia.
    const semLocal = Quadra(id: '2', nome: 'Quadra 2', descricao: '');
    expect(semLocal.localidade, '');
    expect(semLocal.ficaEm(''), isTrue);
    expect(semLocal.ficaEm('MG'), isFalse);
  });

  test('cidade e UF são opcionais, mas a UF precisa existir', () {
    expect(validarUf(''), isNull);
    expect(validarUf('sp'), isNull);
    expect(validarUf('XX'), 'UF inválida');
    expect(validarCidade('A' * 81), isNotNull);
    expect(validarCidade(''), isNull);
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

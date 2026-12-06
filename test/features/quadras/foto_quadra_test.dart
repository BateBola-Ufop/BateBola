import 'dart:convert';

import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/arquivo/escolher_imagem.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/auth/data/autenticacao.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:batebola/features/quadras/presentation/widgets/campo_foto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// PNG de 1x1 pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

Future<void> _irPara(WidgetTester tester, String caminho) async {
  GoRouter.of(tester.element(find.byKey(const Key('logo')))).go(caminho);
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> _preencherEndereco(WidgetTester tester) async {
  const endereco = {
    'rua': 'Rua de Teste',
    'numero': '10',
    'complemento': 'Sala 1',
    'bairro': 'Centro',
    'cidade': 'Mariana',
    'uf': 'MG',
    'cep': '35400000',
  };
  for (final entrada in endereco.entries) {
    await tester.enterText(
      find.descendant(
        of: find.byKey(Key('campo-${entrada.key}')),
        matching: find.byType(TextFormField),
      ),
      entrada.value,
    );
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// O seletor de imagem devolve [imagem] (no teste não há navegador).
void _escolherComo(ImagemEscolhida? imagem) {
  EstadoFoto.escolher = () async => imagem;
}

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
    Autenticacao.atual = AutenticacaoSimulada(logado: true);
  });
  tearDown(() {
    DadosSimulados.reiniciar();
    Autenticacao.atual = AutenticacaoSimulada();
    EstadoFoto.escolher = escolherImagem;
  });

  testWidgets('cadastrar quadra com foto: a foto aparece para o cliente', (
    tester,
  ) async {
    _escolherComo(
      ImagemEscolhida(nome: 'quadra.png', tipo: 'image/png', bytes: _png),
    );
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/nova');

    await tester.enterText(find.byType(TextFormField).at(0), 'Quadra Nova');
    await _preencherEndereco(tester);
    await _tocar(tester, find.byKey(const Key('continuar')));

    // Etapa "Fotos".
    expect(find.text('Sem foto: os clientes veem a foto padrão.'), findsOne);
    await _tocar(tester, find.byKey(const Key('escolher-foto')));

    expect(find.byKey(const Key('previa-foto-nova')), findsOneWidget);
    expect(find.text('Trocar foto'), findsOneWidget);
    expect(find.text('Foto de capa'), findsOneWidget);

    await _tocar(tester, find.byKey(const Key('continuar')));
    await _tocar(tester, find.byKey(const ValueKey('dia-2')));
    await _tocar(tester, find.byKey(const Key('continuar')));
    // A revisão mostra a foto nova.
    expect(find.byKey(const Key('previa-foto-nova')), findsOneWidget);
    await _tocar(tester, find.byKey(const Key('publicar')));

    final quadra = DadosSimulados.todasQuadras().firstWhere(
      (q) => q.nome == 'Quadra Nova',
    );
    expect(quadra.fotoUrl, startsWith('data:image/png;base64,'));

    // O cartão do cliente mostra a foto enviada, não a padrão.
    await _irPara(tester, '/quadras');
    final cartao = find.byKey(ValueKey('ver-horarios-${quadra.id}'));
    final imagem = tester.widget<Image>(
      find.descendant(of: cartao, matching: find.byType(Image)),
    );
    expect(imagem.image, isA<MemoryImage>());
  });

  testWidgets('recusa arquivo que não é JPG, PNG ou WebP', (tester) async {
    _escolherComo(
      ImagemEscolhida(nome: 'quadra.gif', tipo: 'image/gif', bytes: _png),
    );
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await _tocar(tester, find.byKey(const Key('escolher-foto')));

    expect(find.text('Use uma imagem JPG, PNG ou WebP.'), findsOneWidget);
    expect(find.byKey(const Key('previa-foto-nova')), findsNothing);
  });

  testWidgets('editar: remover a foto volta à foto padrão', (tester) async {
    DadosSimulados.editarQuadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: 'Saibro, coberta',
      janelas: DadosSimulados.quadraPorId('1')!.janelas,
      fotoUrl: FotoQuadra(bytes: _png, tipo: 'image/png').dataUrl,
    );
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await _tocar(tester, find.byKey(const Key('remover-foto')));
    expect(find.text('Sem foto: os clientes veem a foto padrão.'), findsOne);
    await _tocar(tester, find.byKey(const Key('salvar')));

    expect(DadosSimulados.quadraPorId('1')!.fotoUrl, isNull);
  });

  testWidgets('editar sem mexer na foto mantém a foto', (tester) async {
    final foto = FotoQuadra(bytes: _png, tipo: 'image/png').dataUrl;
    DadosSimulados.editarQuadra(
      id: '1',
      nome: 'Quadra 1',
      descricao: 'Saibro, coberta',
      janelas: DadosSimulados.quadraPorId('1')!.janelas,
      fotoUrl: foto,
    );
    await _abrirApp(tester);
    await _irPara(tester, '/proprietario/quadras/1/editar');

    await tester.enterText(find.byType(TextFormField).at(1), 'Saibro novo');
    await _tocar(tester, find.byKey(const Key('salvar')));

    final quadra = DadosSimulados.quadraPorId('1')!;
    expect(quadra.descricao, 'Saibro novo');
    expect(quadra.fotoUrl, foto);
  });

  test('a foto precisa ter até 5 MB', () {
    expect(
      FotoQuadra.validar(tipo: 'image/jpeg', tamanho: 5 * 1024 * 1024),
      isNull,
    );
    expect(
      FotoQuadra.validar(tipo: 'image/jpeg', tamanho: 5 * 1024 * 1024 + 1),
      'A imagem deve ter até 5 MB.',
    );
  });
}

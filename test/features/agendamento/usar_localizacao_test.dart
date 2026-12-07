import 'package:batebola/app/app.dart';
import 'package:batebola/core/utils/localizacao/servico_localizacao.dart';
import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/busca_do_topo.dart';

/// Serviço falso: devolve a [cidade] ou lança a [falha].
class _LocalizacaoFalsa extends ServicoLocalizacao {
  _LocalizacaoFalsa({this.cidade, this.falha});

  final CidadeAtual? cidade;
  final MotivoFalhaLocalizacao? falha;
  int chamadas = 0;

  @override
  Future<CidadeAtual> cidadeAtual() async {
    chamadas++;
    if (falha != null) throw FalhaLocalizacao(falha!);
    return cidade!;
  }
}

Future<void> _abrirApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const BateBolaApp());
  await tester.pumpAndSettle();
}

/// Toca no link e aceita o aviso "Podemos usar sua localização?".
Future<void> _aceitarLocalizacao(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('usar-localizacao')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(Dialog),
      matching: find.text('Usar minha localização'),
    ),
  );
  await tester.pumpAndSettle();
}

TextField _campo(WidgetTester tester, Key chave) => tester.widget<TextField>(
  find.descendant(of: find.byKey(chave), matching: find.byType(TextField)),
);

void main() {
  final original = ServicoLocalizacao.atual;

  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.atraso = Duration.zero;
    DadosSimulados.agora = () => DateTime(2026, 12, 1, 9);
  });

  tearDown(() {
    DadosSimulados.reiniciar();
    ServicoLocalizacao.atual = original;
  });

  testWidgets('com a localização permitida, preenche a cidade e filtra a '
      'lista', (tester) async {
    // Seed: Quadra 1 em Ouro Preto - MG, Quadra 3 em João Monlevade - MG.
    final falso = _LocalizacaoFalsa(
      cidade: (cidade: 'João Monlevade', uf: 'MG'),
    );
    ServicoLocalizacao.atual = falso;
    await _abrirApp(tester);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);

    // "Agora não" não pede a posição.
    await tester.tap(find.byKey(const Key('usar-localizacao')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(falso.chamadas, 0);

    await _aceitarLocalizacao(tester);

    expect(falso.chamadas, 1);
    final campo = _campo(tester, const Key('busca-local'));
    expect(campo.controller?.text, 'João Monlevade - MG');
    expect(find.byKey(const Key('localizacao-encontrada')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsNothing);
  });

  testWidgets('com a permissão negada, avisa e leva o cursor ao campo de '
      'cidade', (tester) async {
    ServicoLocalizacao.atual = _LocalizacaoFalsa(
      falha: MotivoFalhaLocalizacao.negada,
    );
    await _abrirApp(tester);

    await _aceitarLocalizacao(tester);

    expect(find.byKey(const Key('aviso-localizacao')), findsOneWidget);
    expect(find.text('Localização não permitida'), findsOneWidget);
    final campo = _campo(tester, const Key('busca-local'));
    expect(campo.focusNode?.hasFocus, isTrue);
    expect(campo.controller?.text, isEmpty);
    // A lista continua com todas as quadras.
    expect(find.byKey(const ValueKey('ver-horarios-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ver-horarios-3')), findsOneWidget);
  });

  testWidgets('no modal de busca, a localização preenche o campo de cidade', (
    tester,
  ) async {
    ServicoLocalizacao.atual = _LocalizacaoFalsa(
      cidade: (cidade: 'Ouro Preto', uf: 'MG'),
    );
    await _abrirApp(tester);
    await rolarAteABuscaDoTopo(tester);
    await tester.tap(find.byKey(const Key('busca-topo')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('modal-busca')),
        matching: find.byKey(const Key('usar-localizacao')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Usar minha localização'),
      ),
    );
    await tester.pumpAndSettle();

    final campo = _campo(tester, const Key('local-modal'));
    expect(campo.controller?.text, 'Ouro Preto - MG');
    // O modal continua aberto, para escolher data e nome antes de buscar.
    expect(find.byKey(const Key('modal-busca')), findsOneWidget);
  });

  group('cidadeDaResposta', () {
    test('lê cidade e UF da BigDataCloud', () {
      expect(
        cidadeDaResposta({
          'city': 'Ouro Preto',
          'locality': 'Centro',
          'principalSubdivisionCode': 'BR-MG',
          'countryCode': 'BR',
        }),
        (cidade: 'Ouro Preto', uf: 'MG'),
      );
    });

    test('usa a localidade quando falta a cidade e ignora UF fora do '
        'Brasil', () {
      expect(
        cidadeDaResposta({
          'city': '',
          'locality': 'Lisboa',
          'principalSubdivisionCode': 'PT-11',
          'countryCode': 'PT',
        }),
        (cidade: 'Lisboa', uf: ''),
      );
    });

    test('sem cidade, devolve null', () {
      expect(cidadeDaResposta({'city': '', 'locality': ''}), isNull);
      expect(cidadeDaResposta('erro'), isNull);
    });

    test('monta o endereço do serviço sem chave', () {
      final uri = ServicoLocalizacaoNavegador.enderecoGeocodificacao((
        latitude: -20.38,
        longitude: -43.5,
      ));
      expect(uri.host, 'api.bigdatacloud.net');
      expect(uri.queryParameters['latitude'], '-20.38');
      expect(uri.queryParameters['localityLanguage'], 'pt');
      expect(uri.queryParameters.containsKey('key'), isFalse);
    });
  });
}

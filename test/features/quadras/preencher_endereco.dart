import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Campo de texto dentro do campo do formulário com a chave [chave].
Finder campoDe(String chave) => find.descendant(
  of: find.byKey(Key(chave)),
  matching: find.byType(TextFormField),
);

/// Preenche a etapa "Localização" do anúncio (ou o endereço da edição) com um
/// endereço válido em Mariana - MG.
Future<void> preencherEndereco(
  WidgetTester tester, {
  String cidade = 'Mariana',
  String estado = 'Minas Gerais',
}) async {
  Future<void> escrever(String chave, String texto) async {
    await tester.ensureVisible(campoDe(chave));
    await tester.enterText(campoDe(chave), texto);
  }

  await escrever('campo-cep', '35420000');
  await escrever('campo-cidade', cidade);
  await escrever('campo-bairro', 'Centro');
  await escrever('campo-rua', 'Rua Direita');
  await escrever('campo-numero', '45');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await escolherEstado(tester, estado);
}

/// Escolhe [estado] na lista "Estado".
Future<void> escolherEstado(WidgetTester tester, String estado) async {
  final campo = find.byKey(const Key('campo-estado'));
  await tester.ensureVisible(campo);
  await tester.pumpAndSettle();
  await tester.tap(campo);
  await tester.pumpAndSettle();
  final opcao = find.text(estado).last;
  await tester.ensureVisible(opcao);
  await tester.pumpAndSettle();
  await tester.tap(opcao);
  await tester.pumpAndSettle();
}

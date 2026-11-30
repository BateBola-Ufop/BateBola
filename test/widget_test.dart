import 'package:batebola/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('abre a tela inicial do BateBola', (tester) async {
    await tester.pumpWidget(const BateBolaApp());

    expect(find.text('BateBola'), findsOneWidget);
    expect(find.text('Em construção'), findsOneWidget);
  });
}

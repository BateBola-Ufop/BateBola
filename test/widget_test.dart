import 'package:batebola/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('abre a tela inicial do BateBola', (tester) async {
    await tester.pumpWidget(const BateBolaApp());
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('BateBola'), findsOneWidget);
    expect(find.text('Reserve uma quadra'), findsOneWidget);
  });
}

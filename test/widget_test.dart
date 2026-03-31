import 'package:flutter_test/flutter_test.dart';
import 'package:spend_cube/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const SpendCubeApp());
    expect(find.text('SpendCube'), findsOneWidget);
  });
}

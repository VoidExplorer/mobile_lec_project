import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_lec_project/main.dart';

void main() {
  testWidgets('Navigation bar switches pages smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Home Page'), findsOneWidget);
    expect(find.text('Habits Page'), findsNothing);
    expect(find.text('Health Page'), findsNothing);

    await tester.tap(find.byIcon(Icons.task_alt));
    await tester.pumpAndSettle();

    expect(find.text('Habits Page'), findsOneWidget);
    expect(find.text('Home Page'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    expect(find.text('Health Page'), findsOneWidget);
  });
}

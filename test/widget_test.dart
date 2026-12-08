import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mobile_lec_project/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Navigation bar switches pages smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Home Page'), findsOneWidget);
    expect(find.text('Health Page'), findsNothing);

    await tester.tap(find.byIcon(Icons.task_alt));
    await tester.pumpAndSettle();

    expect(find.text('Habits').first, findsOneWidget);
    expect(find.text('Home Page'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    expect(find.text('Health Page'), findsOneWidget);
  });
}

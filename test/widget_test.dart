import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cadence_task_planner/main.dart';

void main() {
  testWidgets('CadenceApp renders planner title and initial tasks',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CadenceApp());
    await tester.pumpAndSettle();

    expect(find.text('Cadence'), findsOneWidget);
    expect(find.text('Quick add'), findsOneWidget);
  });
}

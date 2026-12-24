import 'package:flutter_test/flutter_test.dart';
import 'package:temp_root_manager/src/app.dart';

void main() {
  testWidgets('dashboard renders root access and diagnostics', (tester) async {
    await tester.pumpWidget(const TempRootManagerApp());
    expect(find.text('ROOT ACCESS'), findsOneWidget);
    expect(find.text('ROOT MANAGER DETECTION'), findsOneWidget);
    expect(find.text('DEVICE DIAGNOSTICS'), findsOneWidget);
  });
}

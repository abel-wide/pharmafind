import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmafind/main.dart';

void main() {
  testWidgets('PharmaFindApp splash -> welcome -> main flow smoke test', (WidgetTester tester) async {
    // Build PharmaFindApp and render initial Splash frame.
    await tester.pumpWidget(const PharmaFindApp());
    await tester.pump();

    // Verify Animated Splash Screen is shown initially
    expect(find.text('PharmaFind'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    // Let splash animation complete and transition to Welcome/About screen
    await tester.pumpAndSettle();

    // Verify Welcome / About screen is shown
    expect(find.text('PharmaFind'), findsOneWidget);
    expect(find.text('About PharmaFind / ስለ አፕሊኬሽኑ'), findsOneWidget);

    // Tap the Get Started button to navigate into the main app
    final getStartedButton = find.text('ወደ መተግበሪያው ቀጥል (Get Started)');
    expect(getStartedButton, findsOneWidget);
    await tester.ensureVisible(getStartedButton);
    await tester.tap(getStartedButton);
    await tester.pumpAndSettle();

    // Verify main navigation tabs are present
    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('Pharmacies'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}

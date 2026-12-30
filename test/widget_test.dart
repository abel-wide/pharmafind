import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmafind/main.dart';
import 'package:pharmafind/services/language_service.dart';

void main() {
  testWidgets('PharmaFindApp splash -> welcome -> main flow and i18n selector test',
      (WidgetTester tester) async {
    LanguageService().setLanguage(AppLanguage.english);

    // Build PharmaFindApp and render initial Splash frame.
    await tester.pumpWidget(const PharmaFindApp());
    await tester.pump();

    // Verify Animated Splash Screen is shown initially in English
    expect(find.text('PharmaFind'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    // Let splash animation complete and transition to Welcome/About screen
    await tester.pumpAndSettle();

    // Verify Welcome / About screen is shown purely in English
    expect(find.text('About PharmaFind'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Open the i18n Select Language popover on Welcome screen
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    expect(find.text('Select language'), findsOneWidget);
    expect(find.text('Choose your preferred language'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);

    // Select Amharic from popover and verify pure Amharic
    await tester.tap(find.text('አማርኛ').first);
    await tester.pumpAndSettle();
    expect(find.text('መድኃኒት መፈለጊያ'), findsOneWidget);
    expect(find.text('ስለ መድኃኒት መፈለጊያ'), findsOneWidget);
    expect(find.text('ወደ መተግበሪያው ቀጥል'), findsOneWidget);

    // Switch back to English via i18n popover and tap Get Started
    await tester.tap(find.text('አማርኛ').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();

    final getStartedButton = find.text('Get Started');
    expect(getStartedButton, findsOneWidget);
    await tester.ensureVisible(getStartedButton);
    await tester.tap(getStartedButton);
    await tester.pumpAndSettle();

    // Verify main navigation tabs are present in English
    expect(find.text('Medicines'), findsAtLeastNWidgets(1));
    expect(find.text('Pharmacies'), findsAtLeastNWidgets(1));
    expect(find.byType(NavigationBar), findsOneWidget);

    // Toggle language from RoleSwitcherBar i18n selector and verify Amharic navigation labels
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('አማርኛ').first);
    await tester.pumpAndSettle();
    expect(find.text('መድኃኒቶች'), findsAtLeastNWidgets(1));
    expect(find.text('ፋርማሲዎች'), findsAtLeastNWidgets(1));
  });

  testWidgets('Mobile responsive layout test on narrow 320px phone screen',
      (WidgetTester tester) async {
    LanguageService().setLanguage(AppLanguage.english);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const PharmaFindApp());
    await tester.pumpAndSettle();

    final getStartedButton = find.text('Get Started');
    await tester.ensureVisible(getStartedButton);
    await tester.tap(getStartedButton);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });
}

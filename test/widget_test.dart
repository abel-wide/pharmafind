import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmafind/main.dart';
import 'package:pharmafind/screens/auth/login_screen.dart';
import 'package:pharmafind/screens/auth/register_screen.dart';
import 'package:pharmafind/services/auth_service.dart';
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
    expect(find.text('ይግቡ'), findsAtLeastNWidgets(1));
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

  testWidgets('Password hide and show icon toggles obscureText on auth screens',
      (WidgetTester tester) async {
    LanguageService().setLanguage(AppLanguage.english);
    final authService = AuthService();

    // RegisterScreen has Password and Confirm Password toggles
    await tester.pumpWidget(
      MaterialApp(home: RegisterScreen(authService: authService)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.visibility_off_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.visibility_outlined), findsNothing);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));

    // LoginScreen has Password toggle and consistent lock_outline icon
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(authService: authService)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.lock_outline), findsAtLeastNWidgets(1));
    expect(find.byIcon(Icons.key_outlined), findsNothing);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('Navigating Sign In -> Register -> back keeps MainNavigationShell intact',
      (WidgetTester tester) async {
    LanguageService().setLanguage(AppLanguage.english);
    await tester.pumpWidget(const PharmaFindApp());
    await tester.pumpAndSettle();

    final getStartedButton = find.text('Get Started');
    await tester.ensureVisible(getStartedButton);
    await tester.tap(getStartedButton);
    await tester.pumpAndSettle();

    // Open Sign In tab (tab 4)
    await tester.tap(find.text('Sign In').last);
    await tester.pumpAndSettle();
    expect(find.text('Register Here'), findsOneWidget);

    // Tap Register Here -> opens RegisterScreen via push (not pushReplacement)
    final registerBtn = find.text('Register Here');
    await tester.ensureVisible(registerBtn);
    await tester.tap(registerBtn);
    await tester.pumpAndSettle();
    expect(find.text('Customer Registration & Verification'), findsOneWidget);
    expect(find.textContaining('Demo Verification Code'), findsNothing);

    // Popping back must return to MainNavigationShell (never a blank screen)
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}

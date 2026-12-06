import 'package:enrollment_sys_app/app.dart';
import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/user.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:enrollment_sys_app/providers/language_provider.dart';
import 'package:enrollment_sys_app/providers/theme_provider.dart';
import 'package:enrollment_sys_app/screens/auth/register_screen.dart';
import 'package:enrollment_sys_app/screens/student/profile_tab.dart';
import 'package:enrollment_sys_app/widgets/language_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedOutAuth extends AuthProvider {
  @override
  bool get isInitialized => true;
}

class _SignedInAuth extends AuthProvider {
  @override
  User get user =>
      User(id: 1, name: 'Dara', email: 'dara@example.com', role: 'admin');
}

Widget _signedOutApp(LanguageProvider language) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => _SignedOutAuth()),
    ChangeNotifierProvider.value(value: language),
    ChangeNotifierProvider(create: (_) => ThemeProvider()),
  ],
  child: const EnrollmentApp(),
);

/// Header switch above the profile page, wired like the real app.
Widget _profileApp(LanguageProvider language) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => _SignedInAuth()),
    ChangeNotifierProvider.value(value: language),
    ChangeNotifierProvider(create: (_) => ThemeProvider()),
  ],
  child: Consumer<LanguageProvider>(
    builder: (context, language, _) => MaterialApp(
      theme: AppTheme.light,
      locale: language.locale,
      supportedLocales: LanguageProvider.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Scaffold(
        body: Column(
          children: [
            Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
            Expanded(child: ProfileTab()),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('app defaults to Khmer with an English device', (tester) async {
    // A preference left by the earlier switcher must not override the default.
    SharedPreferences.setMockInitialValues({'app_language': 'en'});
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final language = LanguageProvider();
    await language.restore();
    await tester.pumpWidget(_signedOutApp(language));
    await tester.pumpAndSettle();
    final email = find.byType(TextFormField).first;
    await tester.enterText(email, 'dara@gmail.com');
    expect(find.text('ចូលគណនី'), findsWidgets);
    expect(
      tester.widget<TextFormField>(email).controller!.text,
      'dara@gmail.com',
    );
    final submit = find.widgetWithText(FilledButton, 'ចូលគណនី');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('បញ្ចូលពាក្យសម្ងាត់របស់អ្នក'), findsWidgets);

    final register = find.widgetWithText(TextButton, 'ចុះឈ្មោះ');
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('បង្កើតគណនីសិស្សរបស់អ្នក។'), findsOneWidget);
    expect(find.text('Create your student account.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved English choice is restored on launch', (tester) async {
    SharedPreferences.setMockInitialValues({'display_language': 'en'});
    final language = LanguageProvider();
    await language.restore();
    await tester.pumpWidget(_signedOutApp(language));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('header switch and profile sheet change and save language', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final language = LanguageProvider();
    await tester.pumpWidget(_profileApp(language));
    await tester.pumpAndSettle();
    expect(find.text('ការកំណត់'), findsOneWidget);

    // One tap in the header switches to English.
    await tester.tap(find.byKey(const ValueKey('language-en')));
    await tester.pumpAndSettle();
    expect(language.isKhmer, isFalse);
    expect(find.text('Settings'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('display_language'), 'en');

    // The profile page offers the same choice in a sheet.
    final row = find.byKey(const ValueKey('profile-language'));
    await tester.scrollUntilVisible(row, 200);
    expect(
      find.descendant(of: row, matching: find.text('English')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Choose language'), findsOneWidget);
    await tester.tap(find.text('ខ្មែរ').last);
    await tester.pumpAndSettle();
    expect(language.isKhmer, isTrue);
    expect(find.text('ការកំណត់'), findsOneWidget);
    expect(prefs.getString('display_language'), 'km');
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow headers use a single flag button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final language = LanguageProvider();
    await tester.pumpWidget(_profileApp(language));
    await tester.pumpAndSettle();
    expect(find.byType(IconButton), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('language-switch')));
    await tester.pumpAndSettle();
    expect(language.isKhmer, isFalse);
    expect(tester.takeException(), isNull);
  });
}

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/user.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:enrollment_sys_app/providers/theme_provider.dart';
import 'package:enrollment_sys_app/screens/auth/login_screen.dart';
import 'package:enrollment_sys_app/screens/auth/register_screen.dart';
import 'package:enrollment_sys_app/screens/student/profile_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _TestAuth extends AuthProvider {
  final bool loginSucceeds;
  User? _testUser;
  int logoutCalls = 0;

  _TestAuth({this.loginSucceeds = true});

  @override
  User? get user => _testUser;

  @override
  Future<bool> login(String email, String password) async {
    if (!loginSucceeds) return false;
    _testUser = User(id: 1, name: 'Dara', email: email, role: 'student');
    notifyListeners();
    return true;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    _testUser = null;
    notifyListeners();
  }
}

void main() {
  Widget app() => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
  );

  for (final succeeds in [true, false]) {
    testWidgets('login success toast appears only on success: $succeeds', (
      tester,
    ) async {
      final auth = _TestAuth(loginSucceeds: succeeds);
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Consumer<AuthProvider>(
              builder: (context, auth, child) => auth.user == null
                  ? const LoginScreen()
                  : const Scaffold(body: Text('Home')),
            ),
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextFormField).first,
        'dara@example.com',
      );
      await tester.enterText(find.byType(TextFormField).last, 'password');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Signed in successfully'),
        succeeds ? findsOneWidget : findsNothing,
      );
      expect(find.text('Home'), succeeds ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  }

  testWidgets('logout requires confirmation and can be cancelled', (
    tester,
  ) async {
    final auth = _TestAuth();
    addTearDown(auth.dispose);
    await auth.login('dara@example.com', 'password');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Consumer<AuthProvider>(
            builder: (context, auth, child) => Scaffold(
              body: auth.user == null
                  ? const LoginScreen()
                  : const ProfileTab(),
            ),
          ),
        ),
      ),
    );
    final logout = find.widgetWithText(TextButton, 'Log out');
    await tester.scrollUntilVisible(logout, 200);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    expect(auth.logoutCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(auth.user, isNotNull);
    expect(auth.logoutCalls, 0);

    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(auth.logoutCalls, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'login validates locally and opens registration without demo shortcuts',
    (tester) async {
      await tester.pumpWidget(app());
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('Demo accounts (tap to fill)'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, 'student');
      await tester.pumpAndSettle();
      expect(
        tester
            .state<FormFieldState<String>>(find.byType(TextFormField).last)
            .errorText,
        isNull,
      );
      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(
        tester.state<FormFieldState<String>>(fields.at(0)).errorText,
        'Enter your email',
      );
      expect(
        tester.state<FormFieldState<String>>(fields.at(1)).errorText,
        'Enter your password',
      );
      await tester.ensureVisible(find.text('Sign up'));
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Dara');
      await tester.pumpAndSettle();
      for (final field in tester.stateList<FormFieldState<String>>(
        find.byType(TextFormField),
      )) {
        expect(field.errorText, isNull);
      }
      expect(find.byTooltip('Back to sign in'), findsNothing);
      expect(find.text('Phone (optional)'), findsNothing);
      await tester.ensureVisible(find.text('Have an account? Sign in'));
      await tester.tap(find.text('Have an account? Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsNothing);
    },
  );

  testWidgets(
    'registration stays scrollable with a keyboard on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(app());
      await tester.ensureVisible(find.text('Sign up'));
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(3));
      await tester.ensureVisible(fields.at(1));
      await tester.enterText(fields.at(1), 'abcdef');
      await tester.ensureVisible(fields.at(2));
      await tester.enterText(fields.at(2), 'different');
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Create account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

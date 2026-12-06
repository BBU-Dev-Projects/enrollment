import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'providers/admin_enrollments_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/enrollments_provider.dart';
import 'providers/language_provider.dart';
import 'providers/manage_courses_provider.dart';
import 'providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.resolveBaseUrl();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()..restore()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..restore()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..restore()),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => EnrollmentsProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => AdminEnrollmentsProvider()),
        ChangeNotifierProvider(create: (_) => ManageCoursesProvider()),
      ],
      child: DevicePreview(
        enabled: kIsWeb && kDebugMode,
        builder: (context) => const EnrollmentApp(),
      ),
    ),
  );
}

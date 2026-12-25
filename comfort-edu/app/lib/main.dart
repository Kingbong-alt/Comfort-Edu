import 'package:flutter/material.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'core/router.dart';
import 'features/auth/auth_gate.dart'; // <-- agar fayl nomi boshqacha bo'lsa, o'shani yozing
import 'features/shared/extra_features.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();
  runApp(const ComfortEduApp());
}

class ComfortEduApp extends StatelessWidget {
  const ComfortEduApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (_, mode, __) => MaterialApp(
        title: 'Comfort Edu',
        debugShowCheckedModeBanner: false,
        themeMode: mode,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: AppTheme.primary,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: AppTheme.primary,
          brightness: Brightness.dark,
        ),
        home: const AuthGate(),
        onGenerateRoute: appRoutes,
      ),
    );
  }
}

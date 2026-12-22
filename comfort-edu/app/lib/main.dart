import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'core/router.dart';
import 'core/push_service.dart';
import 'features/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();
  try { await Firebase.initializeApp(); await PushService.init(); } catch (_) {}
  runApp(const ComfortEduApp());
}

class ComfortEduApp extends StatelessWidget {
  const ComfortEduApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(title: 'COMFORT EDU', theme: AppTheme.light, debugShowCheckedModeBanner: false, home: const AuthGate(), onGenerateRoute: appRoutes);
}


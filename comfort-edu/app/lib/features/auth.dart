import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../features/shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: AppConfig.supabase.auth.onAuthStateChange,
    initialData: AppConfig.supabase.auth.currentSession != null ? AuthState(AuthChangeEvent.signedIn, AppConfig.supabase.auth.currentSession) : null,
    builder: (context, snapshot) {
      final session = snapshot.data?.session;
      return session == null ? const LoginPage() : const AppShell();
    },
  );
}

class LoginPage extends StatefulWidget { const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState(); }
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool loading = false, obscure = true; String? error;
  Future<void> login() async {
    setState(() { loading = true; error = null; });
    try { await AppConfig.supabase.auth.signInWithPassword(email: email.text.trim(), password: password.text); }
    on AuthException catch (e) { setState(() => error = e.message); }
    finally { if (mounted) setState(() => loading = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(body: Center(child: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(28), child: Column(children: [
    const Icon(Icons.school_rounded, size: 72, color: AppTheme.primary), const SizedBox(height: 12),
    const Text('COMFORT EDU', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppTheme.primary)),
    const Text('Ta\'lim boshqaruv platformasi', style: TextStyle(color: AppTheme.muted)), const SizedBox(height: 36),
    TextField(controller: email, decoration: const InputDecoration(labelText: 'Elektron pochta', prefixIcon: Icon(Icons.email_outlined))), const SizedBox(height: 14),
    TextField(controller: password, obscureText: obscure, decoration: InputDecoration(labelText: 'Parol', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => obscure = !obscure)))),
    if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: AppTheme.danger))), const SizedBox(height: 24),
    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: loading ? null : login, child: loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white)) : const Text('Kirish'))),
    const SizedBox(height: 16), const Text('Hisobni administrator yaratadi', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
  ])))));
}

import 'package:flutter/material.dart';

final class AppTheme {
  static const primary = Color(0xFF1E5EFF);
  static const primaryDark = Color(0xFF0B3CC4);
  static const accent = Color(0xFFE8F0FF);
  static const success = Color(0xFF17A673);
  static const warning = Color(0xFFF5A524);
  static const danger = Color(0xFFE5484D);
  static const text = Color(0xFF14213D);
  static const muted = Color(0xFF6B7280);
  static const bg = Color(0xFFF6F8FC);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: primary, surface: Colors.white, primary: primary),
    scaffoldBackgroundColor: bg,
    fontFamily: 'Inter',
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: text, elevation: 0, centerTitle: true, surfaceTintColor: Colors.white),
    cardTheme: CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), color: Colors.white),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)), filled: true, fillColor: Colors.white),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(selectedItemColor: primary, unselectedItemColor: muted, backgroundColor: Colors.white, elevation: 8, type: BottomNavigationBarType.fixed),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? action;
  const SectionTitle(this.title, {this.action, super.key});
  @override Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text))),
    if (action != null) action!,
  ]);
}

class ProfileAvatar extends StatelessWidget {
  final String? url;
  final VoidCallback? onTap;
  const ProfileAvatar({this.url, this.onTap, super.key});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: CircleAvatar(radius: 20, backgroundColor: AppTheme.accent,
      backgroundImage: url != null && url!.isNotEmpty ? NetworkImage(url!) : null,
      child: url == null || url!.isEmpty ? const Icon(Icons.person, color: AppTheme.primary) : null),
  );
}

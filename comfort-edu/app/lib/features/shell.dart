import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../data/repo.dart';

import 'student/student_pages.dart';
import 'teacher/teacher_pages.dart';
import 'admin/admin_pages.dart';

class AppShell extends StatefulWidget {
  final int initialTab;
  const AppShell({this.initialTab = 0, super.key});
  @override State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  String role = 'admin';
  bool loading = true;

  @override void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final r = await Repo.myRole();
      if (mounted) setState(() { role = r; tab = widget.initialTab; loading = false; });
    } catch (_) {
      if (mounted) setState(() { role = 'admin'; tab = widget.initialTab; loading = false; });
    }
  }

  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final isAdmin = role == 'admin';
    final isTeacher = role == 'teacher';
    final tabs = isAdmin
      ? const [Icons.dashboard_outlined, Icons.people_outline, Icons.groups_outlined, Icons.chat_bubble_outline, Icons.notifications_none]
      : const [Icons.home_outlined, Icons.calendar_month_outlined, Icons.admin_panel_settings_outlined, Icons.chat_bubble_outline, Icons.notifications_none];
    final labels = isAdmin
      ? const ['Boshqaruv', 'O\'quvchilar', 'Guruhlar', 'Xabarlar', 'Bildirishnomalar']
      : const [AppStrings.home, AppStrings.lessons, AppStrings.admin, AppStrings.chats, AppStrings.notifications];
    final pages = isAdmin
      ? const [AdminDashboard(), AdminStudents(), AdminGroups(), ChatPage(), NotificationsPage()]
      : isTeacher
        ? const [TeacherHome(), TeacherLessons(), ChatPage(), ChatPage(), NotificationsPage()]
        : const [StudentHome(), StudentLessons(), StudentAdminPage(), ChatPage(), NotificationsPage()];
    return Scaffold(
      appBar: AppBar(title: Text(isAdmin ? 'COMFORT EDU • Boshqaruv' : 'COMFORT EDU'), actions: [
        IconButton(icon: const Icon(Icons.logout), tooltip: AppStrings.logout, onPressed: () async { await AppConfig.supabase.auth.signOut(); }),
        const Padding(padding: EdgeInsets.only(right: 12), child: ProfileAvatar()),
      ]),
      body: IndexedStack(index: tab > pages.length - 1 ? 0 : tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [for (int i = 0; i < labels.length; i++) NavigationDestination(icon: Icon(tabs[i]), label: labels[i])],
      ),
      floatingActionButton: !isAdmin && tab == 3
        ? FloatingActionButton(onPressed: () => Navigator.of(context).pushNamed('/call'), child: const Icon(Icons.video_call))
        : null,
    );
  }
}

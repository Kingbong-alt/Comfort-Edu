import 'package:flutter/material.dart';
import '../features/shell.dart';
import '../features/shared/call.dart';
import '../features/shared/profile.dart';
import '../features/admin/admin_pages.dart';

Route<dynamic>? appRoutes(RouteSettings settings) {
  switch (settings.name) {
    case '/call': return MaterialPageRoute(builder: (_) => const CallPage(), settings: settings);
    case '/profile': return MaterialPageRoute(builder: (_) => const ProfilePage(), settings: settings);
    case '/admin/teachers': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'teacher_profiles', title: 'O\'qituvchilar'), settings: settings);
    case '/admin/groups': return MaterialPageRoute(builder: (_) => const AdminGroups(), settings: settings);
    case '/admin/classrooms': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'classrooms', title: 'Xonalar'), settings: settings);
    case '/admin/schedule': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'lessons', title: 'Dars jadvali'), settings: settings);
    case '/admin/attendance': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'attendance', title: 'Davomat'), settings: settings);
    case '/admin/homework': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'homework', title: 'Uy vazifasi'), settings: settings);
    case '/admin/news': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'announcements', title: 'Yangiliklar'), settings: settings);
    case '/admin/notifications': return MaterialPageRoute(builder: (_) => const AdminSimpleList(table: 'notifications', title: 'Bildirishnomalar'), settings: settings);
    default: return null;
  }
}

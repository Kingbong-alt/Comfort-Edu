import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';


class NotificationsPage extends StatefulWidget { const NotificationsPage({super.key});
  @override State<NotificationsPage> createState() => _NotificationsPageState(); }
class _NotificationsPageState extends State<NotificationsPage> {
  late final StreamSubscription _sub;
  List<Map<String, dynamic>> items = [];
  @override void initState() { super.initState(); load(); _sub = AppConfig.supabase.channel('notif-${Repo.uid}').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'notifications', callback: (_) => load()).subscribe(); }
  @override void dispose() { _sub.cancel(); AppConfig.supabase.removeChannel(AppConfig.supabase.channel('notif-${Repo.uid}')); super.dispose(); }
  Future<void> load() async { final d = await Repo.myNotifications(); if (mounted) setState(() => items = d); }
  @override Widget build(BuildContext context) => Scaffold(body: items.isEmpty ? const Center(child: Text(AppStrings.noData)) : ListView.separated(
    padding: const EdgeInsets.all(16), itemCount: items.length,
    separatorBuilder: (_, __) => const SizedBox(height: 10),
    itemBuilder: (_, i) { final n = items[i]; return Card(child: ListTile(
      leading: CircleAvatar(backgroundColor: AppTheme.accent, child: Icon(n['is_read'] == true ? Icons.notifications : Icons.notifications_active, color: AppTheme.primary)),
      title: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(n['body'] ?? ''), trailing: Text((n['created_at'] ?? '').toString().substring(0, 10)),
      onTap: () async { await AppConfig.supabase.from('notifications').update({'is_read': true}).eq('id', n['id']); load(); },
    )); }));
}

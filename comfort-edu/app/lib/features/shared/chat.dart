import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';


class ChatPage extends StatefulWidget { const ChatPage({super.key});
  @override State<ChatPage> createState() => _ChatPageState(); }
class _ChatPageState extends State<ChatPage> {
  List<Map<String, dynamic>> convs = [], msgs = [];
  String? selected;
  final controller = TextEditingController();
  late final StreamSubscription _sub;
  @override void initState() { super.initState(); loadConvs(); }
  @override void dispose() { if (selected != null) _sub.cancel(); controller.dispose(); super.dispose(); }
  Future<void> loadConvs() async { final d = await Repo.conversations(); if (mounted) setState(() => convs = d); }
  Future<void> open(String id) async {
    await _sub.cancel();
    setState(() { selected = id; msgs = []; });
    msgs = await Repo.messages(id);
    for (final m in msgs) { if (m['sender_id'] != Repo.uid) await AppConfig.supabase.from('message_reads').upsert({'message_id': m['id'], 'user_id': Repo.uid}); }
    if (mounted) setState(() {});
    _sub = AppConfig.supabase.channel('chat-$id').onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'conversation_id', value: id), callback: (p) { setState(() => msgs.add(p.newRecord)); }).subscribe();
  }
  Future<void> send() async { if (controller.text.trim().isEmpty || selected == null) return; await Repo.sendMessage(selected!, controller.text.trim()); controller.clear(); }
  @override Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 280, child: Container(decoration: const BoxDecoration(color: Colors.white, border: Border(right: BorderSide(color: Color(0xFFE5E7EB)))), child: ListView.builder(itemCount: convs.length, itemBuilder: (_, i) { final c = convs[i]; return ListTile(title: Text(c['title'] ?? 'Suhbat', maxLines: 1), subtitle: Text(c['type'] ?? ''), selected: selected == c['id'], onTap: () => open(c['id'])); }))),
    Expanded(child: Column(children: [
      if (selected != null) Padding(padding: const EdgeInsets.all(12), child: Row(children: [Text('Suhbat', style: Theme.of(context).textTheme.titleMedium), const Spacer(), IconButton(icon: const Icon(Icons.call), onPressed: () => Navigator.of(context).pushNamed('/call')), IconButton(icon: const Icon(Icons.videocam), onPressed: () => Navigator.of(context).pushNamed('/call'))])),
      Expanded(child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: msgs.length, itemBuilder: (_, i) { final m = msgs[i]; final mine = m['sender_id'] == Repo.uid; return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: mine ? AppTheme.primary : Colors.white, borderRadius: BorderRadius.circular(14)), child: Text(m['body'] ?? '', style: TextStyle(color: mine ? Colors.white : AppTheme.text)))); })),
      if (selected != null) Padding(padding: const EdgeInsets.all(12), child: Row(children: [Expanded(child: TextField(controller: controller, decoration: const InputDecoration(hintText: 'Xabar yozing...'))), IconButton.filled(onPressed: send, icon: const Icon(Icons.send))])),
    ])),
  ]);
}

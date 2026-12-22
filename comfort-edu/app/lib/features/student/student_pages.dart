import 'package:flutter/material.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repo.dart';
import '../shared/notifications.dart';
import '../shared/chat.dart';
import '../shared/profile.dart';
export '../shared/notifications.dart';
export '../shared/chat.dart';
export '../shared/profile.dart';

class StudentHome extends StatefulWidget { const StudentHome({super.key});
  @override State<StudentHome> createState() => _StudentHomeState(); }
class _StudentHomeState extends State<StudentHome> {
  List<LessonItem> lessons = []; List<HomeworkItem> homework = []; List<AnnouncementItem> news = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final l = await Repo.myLessons(); final h = await Repo.myHomework(); final n = await Repo.announcements(); if (mounted) setState(() { lessons = l; homework = h; news = n; loading = false; }); }
  @override Widget build(BuildContext context) => RefreshIndicator(onRefresh: load, child: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
    const SectionTitle('Yangiliklar'), const SizedBox(height: 10),
    SizedBox(height: 140, child: PageView(children: news.isEmpty ? [const Card(child: Center(child: Text('Yangilik yo\'q')))] : news.take(4).map((n) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text(n.body, maxLines: 3)])))).toList())),
    const SizedBox(height: 22), const SectionTitle('Bugungi darslar'), const SizedBox(height: 10),
    ...lessons.take(5).map((l) => Card(child: ListTile(title: Text(l.subject, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${l.start} - ${l.end} • Xona ${l.classroom}'), trailing: Chip(label: Text(l.status == 'completed' ? 'Yakunlangan' : 'Rejalashtirilgan'))))),
    const SizedBox(height: 12), const SectionTitle('Uy vazifalari'), const SizedBox(height: 10),
    ...homework.map((h) => Card(child: ListTile(leading: const Icon(Icons.assignment_outlined, color: AppTheme.primary), title: Text(h.subject), subtitle: Text(h.description, maxLines: 2)))),
  ]));
}

class StudentLessons extends StatefulWidget { const StudentLessons({super.key});
  @override State<StudentLessons> createState() => _StudentLessonsState(); }
class _StudentLessonsState extends State<StudentLessons> {
  List<LessonItem> items = []; bool loading = true; int selectedDay = DateTime.now().weekday;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final d = await Repo.myLessons(); if (mounted) setState(() { items = d; loading = false; }); }
  @override Widget build(BuildContext context) => Column(children: [
    SizedBox(height: 60, child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), itemCount: 7, itemBuilder: (_, i) { final d = i + 1; return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(['','Dushanba','Seshanba','Chorshanba','Payshanba','Juma','Shanba','Yakshanba'][d]), selected: selectedDay == d, onSelected: (_) => setState(() => selectedDay = d))); })),

    Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : items.isEmpty ? const Center(child: Text('Darslar yo\'q')) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: items.length, itemBuilder: (_, i) { final l = items[i]; return Card(child: ListTile(title: Text('${l.subject} • ${l.group}'), subtitle: Text('O\'qituvchi: ${l.teacher.isEmpty ? "—" : l.teacher}\nXona: ${l.classroom}\n${l.start} — ${l.end}'), isThreeLine: true)); })),
  ]);
}

class StudentAdminPage extends StatefulWidget { const StudentAdminPage({super.key});
  @override State<StudentAdminPage> createState() => _StudentAdminPageState(); }
class _StudentAdminPageState extends State<StudentAdminPage> {
  final type = TextEditingController(), text = TextEditingController(); String? msg;
  Future<void> submit() async { await AppConfig.supabase.from('absence_requests').insert({'student_id': Repo.uid, 'reason': '${type.text}: ${text.text}'}); setState(() => msg = 'So\'rov administratorga yuborildi'); type.clear(); text.clear(); }
  @override Widget build(BuildContext context) => SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Text('Administrator bilan aloqa', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.text)), const SizedBox(height: 8),
    const Text('Davomat, muammo yoki yordam so\'rovi yuboring', style: TextStyle(color: AppTheme.muted)), const SizedBox(height: 20),
    TextField(controller: type, decoration: const InputDecoration(labelText: 'Mavzu', hintText: 'Absentlik / Muammo / Yordam')), const SizedBox(height: 12),
    TextField(controller: text, maxLines: 5, decoration: const InputDecoration(labelText: 'Tavsif')), const SizedBox(height: 16),
    ElevatedButton(onPressed: submit, child: const Text(AppStrings.send)),
    if (msg != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg!, style: const TextStyle(color: AppTheme.success))),
  ]));
}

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

class TeacherHome extends StatefulWidget { const TeacherHome({super.key});
  @override State<TeacherHome> createState() => _TeacherHomeState(); }
class _TeacherHomeState extends State<TeacherHome> {
  List<LessonItem> lessons = []; List<AnnouncementItem> news = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final l = await Repo.myLessons(); final n = await Repo.announcements(); if (mounted) setState(() { lessons = l; news = n; loading = false; }); }
  @override Widget build(BuildContext context) => RefreshIndicator(onRefresh: load, child: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [Expanded(child: _Stat('Bugungi dars soati', '${lessons.length}')), const SizedBox(width: 10), Expanded(child: _Stat('Guruhlar soni', '${lessons.map((e) => e.group).toSet().length}'))]),
    const SizedBox(height: 22), const SectionTitle('Bugungi jadval'), const SizedBox(height: 10),
    ...lessons.map((l) => Card(child: ListTile(title: Text('${l.start} — ${l.end} • ${l.subject}'), subtitle: Text('${l.group} • Xona ${l.classroom}')))),
    const SizedBox(height: 12), const SectionTitle('Kurs yangiliklari'), const SizedBox(height: 10),
    ...news.map((n) => Card(child: ListTile(title: Text(n.title), subtitle: Text(n.body, maxLines: 2)))),
  ]));
}
class _Stat extends StatelessWidget { final String label, value; const _Stat(this.label, this.value, {super.key});
  @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.primary)), const SizedBox(height: 4), Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted))]))); }

class TeacherLessons extends StatefulWidget { const TeacherLessons({super.key});
  @override State<TeacherLessons> createState() => _TeacherLessonsState(); }
class _TeacherLessonsState extends State<TeacherLessons> {
  List<LessonItem> lessons = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final d = await Repo.myLessons(); if (mounted) setState(() { lessons = d; loading = false; }); }
  @override Widget build(BuildContext context) => loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: lessons.length, itemBuilder: (_, i) {
    final l = lessons[i]; return Card(child: Column(children: [
      ListTile(title: Text(l.group, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${l.start} — ${l.end}\nFan: ${l.subject}\nXona: ${l.classroom}'), isThreeLine: true,
        trailing: IconButton(icon: const Icon(Icons.arrow_forward_ios), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GroupDetail(lesson: l))))),
      Padding(padding: const EdgeInsets.only(bottom: 12), child: ElevatedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GroupDetail(lesson: l))), icon: const Icon(Icons.people), label: const Text('Talabalar va davomat'))),
    ]));
  });
}

class GroupDetail extends StatefulWidget { final LessonItem lesson; const GroupDetail({required this.lesson, super.key});
  @override State<GroupDetail> createState() => _GroupDetailState(); }
class _GroupDetailState extends State<GroupDetail> {
  List<Map<String, dynamic>> students = []; String? error;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final gid = (await AppConfig.supabase.from('lessons').select('group_id').eq('id', widget.lesson.id).single())['group_id']; final rows = await Repo.groupStudents(gid); if (mounted) setState(() => students = rows); }
  Future<void> mark(String id, String status) async { try { await Repo.markAttendance(widget.lesson.id, id, status); } catch (e) { setState(() => error = e.toString()); } }
  bool get canEnd => widget.lesson.status != 'completed';
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.lesson.group)), body: Column(children: [
    Expanded(child: ListView.builder(itemCount: students.length, itemBuilder: (_, i) { final p = students[i]; return Card(child: ListTile(leading: ProfileAvatar(url: p['avatar_url']), title: Text('${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(icon: const Icon(Icons.check_circle, color: AppTheme.success), tooltip: AppStrings.present, onPressed: () => mark(p['id'], 'present')),
      IconButton(icon: const Icon(Icons.access_time, color: AppTheme.warning), tooltip: AppStrings.late, onPressed: () => mark(p['id'], 'late')),
      IconButton(icon: const Icon(Icons.cancel, color: AppTheme.danger), tooltip: AppStrings.absent, onPressed: () => mark(p['id'], 'absent')),
    ]))); })),
    if (error != null) Text(error!, style: const TextStyle(color: AppTheme.danger)),
    Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: canEnd ? () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => EndLessonSheet(lesson: widget.lesson)) : null, icon: const Icon(Icons.check), label: Text(canEnd ? AppStrings.endLesson : 'Dars yakunlangan')))),
  ]));
}

class EndLessonSheet extends StatefulWidget { final LessonItem lesson; const EndLessonSheet({required this.lesson, super.key});
  @override State<EndLessonSheet> createState() => _EndLessonSheetState(); }
class _EndLessonSheetState extends State<EndLessonSheet> { final desc = TextEditingController(); bool busy = false; String? error;
  @override Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('Uy vazifasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)), const SizedBox(height: 12),
    TextField(controller: desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Vazifa tavsifi')), const SizedBox(height: 12),
    TextButton.icon(onPressed: () {}, icon: const Icon(Icons.attach_file), label: const Text('Fayl qo\'shish')),
    if (error != null) Text(error!, style: const TextStyle(color: AppTheme.danger)),
    const SizedBox(height: 12),
    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: busy ? null : () async { setState(() => busy = true); try { await Repo.completeLesson(widget.lesson.id, (await AppConfig.supabase.from('lessons').select('group_id').eq('id', widget.lesson.id).single())['group_id'], desc.text); if (context.mounted) Navigator.pop(context); } catch (e) { setState(() => error = e.toString()); busy = false; } }, child: const Text('Tasdiqlash va saqlash'))),
  ]));
}

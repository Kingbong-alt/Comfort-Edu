import 'package:flutter/material.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../shared/telegram_service.dart';

class TeacherGroupsPage extends StatefulWidget {
  const TeacherGroupsPage({super.key});
  @override
  State<TeacherGroupsPage> createState() => _TeacherGroupsPageState();
}

class _TeacherGroupsPageState extends State<TeacherGroupsPage> {
  List groups = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await AppConfig.supabase.from('groups').select('id,name,capacity');
      if (mounted) {
        setState(() {
          groups = List.from(d);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mening guruhlarim')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text('Xatolik: $error'))
              : groups.isEmpty
                  ? const Center(child: Text('Guruhlar topilmadi'))
                  : RefreshIndicator(
                      onRefresh: load,
                      child: ListView.builder(
                        itemCount: groups.length,
                        itemBuilder: (_, i) {
                          final g = groups[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              leading: const Icon(Icons.groups, color: AppTheme.primary),
                              title: Text(g['name'] ?? 'Guruh', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Sig\'im: ${g['capacity'] ?? 20}'),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TeacherAttendancePage(
                                    groupId: g['id'].toString(),
                                    groupName: g['name'] ?? 'Guruh',
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class TeacherAttendancePage extends StatefulWidget {
  final String groupId;
  final String groupName;
  const TeacherAttendancePage({required this.groupId, required this.groupName, super.key});
  @override
  State<TeacherAttendancePage> createState() => _TeacherAttendancePageState();
}

class _TeacherAttendancePageState extends State<TeacherAttendancePage> {
  List members = [];
  Map<String, String> statuses = {}; // studentId -> present | absent | excused
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final links = await AppConfig.supabase
          .from('group_students')
          .select('student_id')
          .eq('group_id', widget.groupId);
      final studs = await AppConfig.supabase
          .from('profiles')
          .select('id,first_name,last_name,phone,is_registry,coins,telegram_chat_id')
          .eq('role', 'student');

      final ids = links.map((e) => e['student_id'].toString()).toSet();
      final m = studs.where((s) => ids.contains(s['id'].toString())).toList();

      if (mounted) {
        setState(() {
          members = List.from(m);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
      }
    }
  }

  Future<void> markAttendance(String studentId, String status) async {
    setState(() => statuses[studentId] = status);
    try {
      await AppConfig.supabase.from('attendance').insert({
        'group_id': widget.groupId,
        'student_id': studentId,
        'status': status,
      });
      if (status == 'present') {
        final s = members.firstWhere((e) => e['id'].toString() == studentId);
        final currentCoins = (s['coins'] is int) ? s['coins'] as int : 0;
        await AppConfig.supabase
            .from('profiles')
            .update({'coins': currentCoins + 5})
            .eq('id', studentId);
        s['coins'] = currentCoins + 5;
      }
      if (status == 'absent') {
        final s = members.firstWhere((e) => e['id'].toString() == studentId);
        await TelegramService.notifyAbsent(
          chatId: s['telegram_chat_id']?.toString(),
          studentName: '${s['first_name'] ?? ''} ${s['last_name'] ?? ''}'.trim(),
          groupName: widget.groupName,
        );
      }
      if (mounted) {
        final label = status == 'present' ? 'Keldi (+5 ball)' : status == 'absent' ? 'Kelmadi' : 'Sababli';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Belgilandi: $label')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.groupName} — Davomat')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : members.isEmpty
              ? const Center(child: Text('Guruhda o\'quvchilar yo\'q'))
              : ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (_, i) {
                    final r = members[i];
                    final id = r['id'].toString();
                    final isReg = r['is_registry'] == true;
                    final st = statuses[id];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r['first_name'] ?? ''} ${r['last_name'] ?? ''}',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                Text('${r['phone'] ?? '—'}  •  ⭐ ${r['coins'] ?? 0} ball', style: const TextStyle(color: AppTheme.muted)),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: st == 'present' ? Colors.green : Colors.grey.shade200,
                                          foregroundColor: st == 'present' ? Colors.white : Colors.black87,
                                        ),
                                        onPressed: () => markAttendance(id, 'present'),
                                        child: const Text('Keldi'),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: st == 'absent' ? Colors.red : Colors.grey.shade200,
                                          foregroundColor: st == 'absent' ? Colors.white : Colors.black87,
                                        ),
                                        onPressed: () => markAttendance(id, 'absent'),
                                        child: const Text('Kelmadi'),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: st == 'excused' ? Colors.orange : Colors.grey.shade200,
                                          foregroundColor: st == 'excused' ? Colors.white : Colors.black87,
                                        ),
                                        onPressed: () => markAttendance(id, 'excused'),
                                        child: const Text('Sababli'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (isReg)
                            Positioned(
                              top: 8,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'REESTR',
                                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
class TeacherHome extends StatelessWidget {
  const TeacherHome({super.key});
  @override
  Widget build(BuildContext context) => const TeacherGroupsPage();
}

class TeacherLessons extends StatelessWidget {
  const TeacherLessons({super.key});
  @override
  Widget build(BuildContext context) => const TeacherGroupsPage();
}

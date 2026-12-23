import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';
import '../shared/notifications.dart';
import '../shared/chat.dart';
import '../shared/profile.dart';
export '../shared/notifications.dart';
export '../shared/chat.dart';
export '../shared/profile.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List stats = [];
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
      final s = await Repo.adminStats();
      if (mounted) {
        setState(() {
          stats = s;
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
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Boshqaruv paneli',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppTheme.text),
        ),
        const SizedBox(height: 16),
        if (error != null)
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Xatolik: $error', style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: load, child: const Text('Qayta urinish')),
                ],
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
            ),
            itemCount: stats.length,
            itemBuilder: (_, i) {
              final s = stats[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(s['icon'], color: AppTheme.primary, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s['value']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                            Text(s['label'], style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 20),
        const SectionTitle('Tezkor boshqaruv'),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Link('O\'qituvchilar', Icons.person_outline, '/admin/teachers'),
            _Link('Guruhlar', Icons.groups_outlined, '/admin/groups'),
            _Link('Xonalar', Icons.meeting_room_outlined, '/admin/classrooms'),
            _Link('Dars jadvali', Icons.calendar_month_outlined, '/admin/schedule'),
            _Link('Davomat', Icons.checklist_outlined, '/admin/attendance'),
            _Link('Uy vazifasi', Icons.assignment_outlined, '/admin/homework'),
            _Link('Yangiliklar', Icons.campaign_outlined, '/admin/news'),
            _Link('Bildirishnomalar', Icons.notifications_outlined, '/admin/notifications'),
          ],
        ),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  final String label;
  final IconData icon;
  final String route;
  const _Link(this.label, this.icon, this.route, {super.key});
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: () => Navigator.pushNamed(context, route),
        icon: Icon(icon),
        label: Text(label),
      );
}

class AdminStudents extends StatefulWidget {
  const AdminStudents({super.key});
  @override
  State<AdminStudents> createState() => _AdminStudentsState();
}

class _AdminStudentsState extends State<AdminStudents> {
  List rows = [];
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
      final d = await AppConfig.supabase
          .from('profiles')
          .select()
          .eq('role', 'student')
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          rows = List.from(d);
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

  Future<void> add() async {
    final firstName = TextEditingController();
    final lastName = TextEditingController();
    final age = TextEditingController();
    final phone = TextEditingController();
    final loginEmail = TextEditingController();
    final password = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Yangi o\'quvchi'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: firstName, decoration: const InputDecoration(labelText: 'Ism')),
              const SizedBox(height: 8),
              TextField(controller: lastName, decoration: const InputDecoration(labelText: 'Familiya')),
              const SizedBox(height: 8),
              TextField(controller: age, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Yoshi')),
              const SizedBox(height: 8),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon raqami')),
              const SizedBox(height: 8),
              TextField(controller: loginEmail, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Login (email)')),
              const SizedBox(height: 8),
              TextField(controller: password, decoration: const InputDecoration(labelText: 'Parol (kamida 6 belgi)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text(AppStrings.save)),
        ],
      ),
    );

    if (ok == true) {
      try {
        final email = loginEmail.text.trim();
        final pass = password.text.trim();
        if (email.isEmpty || pass.length < 6) {
          throw Exception('Login (email) kiriting va parol kamida 6 ta belgi bo\'lsin');
        }

        final client = HttpClient();
        final req = await client.postUrl(
          Uri.parse('${AppConfig.supabaseUrl}/auth/v1/signup'),
        );
        req.headers.set('apikey', AppConfig.supabaseAnonKey);
        req.headers.set('Authorization', 'Bearer ${AppConfig.supabaseAnonKey}');
        req.headers.set('Content-Type', 'application/json');
        req.write(jsonEncode({
          'email': email,
          'password': pass,
          'data': {
            'role': 'student',
            'first_name': firstName.text.trim(),
            'last_name': lastName.text.trim(),
            'phone': phone.text.trim(),
          },
        }));

        final httpRes = await req.close();
        final body = await httpRes.transform(utf8.decoder).join();
        client.close();

        final json = jsonDecode(body) as Map<String, dynamic>;
        if (httpRes.statusCode >= 400) {
          throw Exception(json['msg'] ?? json['error_description'] ?? json['message'] ?? body);
        }

        final newUserId = (json['user']?['id'] ?? json['id'])?.toString();
        if (newUserId == null || newUserId.isEmpty) {
          throw Exception('Foydalanuvchi ID olinmadi: $body');
        }

        await AppConfig.supabase.from('profiles').upsert({
          'id': newUserId,
          'role': 'student',
          'first_name': firstName.text.trim(),
          'last_name': lastName.text.trim(),
          'phone': phone.text.trim(),
          'age': int.tryParse(age.text.trim()),
          'is_active': true,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('O\'quvchi qo\'shildi! Login: $email')),
          );
        }
        load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.students)),
        floatingActionButton: FloatingActionButton(onPressed: add, child: const Icon(Icons.add)),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Xatolik: $error')))
                : rows.isEmpty
                    ? const Center(child: Text(AppStrings.noData))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          final active = r['is_active'] == true;
                          final ageText = r['age'] != null ? ' • ${r['age']} yosh' : '';
                          return Card(
                            child: ListTile(
                              title: Text('${r['first_name'] ?? ''} ${r['last_name'] ?? ''}$ageText'),
                              subtitle: Text(r['phone'] ?? '—'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(active ? Icons.person_off : Icons.person),
                                    onPressed: () async {
                                      await AppConfig.supabase.from('profiles').update({'is_active': !active}).eq('id', r['id']);
                                      load();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete),
                                    onPressed: () async {
                                      await AppConfig.supabase.from('profiles').delete().eq('id', r['id']);
                                      load();
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      );
}

class AdminGroups extends StatefulWidget {
  const AdminGroups({super.key});
  @override
  State<AdminGroups> createState() => _AdminGroupsState();
}

class _AdminGroupsState extends State<AdminGroups> {
  List rows = [];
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
      final d = await AppConfig.supabase.from('groups').select('id,name,capacity,is_active');
      if (mounted) {
        setState(() {
          rows = List.from(d);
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

  Future<void> add() async {
    final c = TextEditingController(), cap = TextEditingController(text: '30');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Yangi guruh'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: c, decoration: const InputDecoration(labelText: 'Guruh nomi')),
            TextField(controller: cap, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sig\'im')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text(AppStrings.save)),
        ],
      ),
    );
    if (ok == true) {
      try {
        await AppConfig.supabase.from('groups').insert({'name': c.text, 'capacity': int.tryParse(cap.text) ?? 30});
        load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.groups)),
        floatingActionButton: FloatingActionButton(onPressed: add, child: const Icon(Icons.add)),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Xatolik: $error')))
                : rows.isEmpty
                    ? const Center(child: Text(AppStrings.noData))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) => Card(
                          child: ListTile(
                            title: Text(rows[i]['name'] ?? ''),
                            subtitle: Text('Sig\'im: ${rows[i]['capacity']}'),
                            trailing: const Icon(Icons.arrow_forward_ios),
                          ),
                        ),
                      ),
      );
}

class AdminSimpleList extends StatefulWidget {
  final String table, title;
  const AdminSimpleList({required this.table, required this.title, super.key});
  @override
  State<AdminSimpleList> createState() => _AdminSimpleListState();
}

class _AdminSimpleListState extends State<AdminSimpleList> {
  List rows = [];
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
      final d = await AppConfig.supabase
          .from(widget.table)
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          rows = List.from(d);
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Xatolik: $error'),
                    ),
                  )
                : rows.isEmpty
                    ? const Center(child: Text(AppStrings.noData))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) => Card(
                          child: ListTile(
                            title: Text(
                              rows[i]['title'] ??
                                  rows[i]['name'] ??
                                  rows[i]['description'] ??
                                  rows[i]['id'].toString(),
                            ),
                            subtitle: Text(
                              rows[i]['body'] ?? rows[i]['room_number'] ?? '',
                            ),
                          ),
                        ),
                      ),
      );
}

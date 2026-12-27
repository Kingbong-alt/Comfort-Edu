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
import '../shared/crm_extras.dart';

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
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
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
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPayments()),
                ),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('To\'lovlar'),
              ),
              ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CoinShopPage(isAdmin: true)),
            ),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Coin do\'koni'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminLeadsPage()),
            ),
            icon: const Icon(Icons.person_search_outlined),
            label: const Text('Lidlar'),
          ),
              const _Link('O\'qituvchilar', Icons.person_outline, '/admin/teachers'),
              const _Link('Guruhlar', Icons.groups_outlined, '/admin/groups'),
              const _Link('Xonalar', Icons.meeting_room_outlined, '/admin/classrooms'),
              const _Link('Dars jadvali', Icons.calendar_month_outlined, '/admin/schedule'),
              const _Link('Davomat', Icons.checklist_outlined, '/admin/attendance'),
              const _Link('Uy vazifasi', Icons.assignment_outlined, '/admin/homework'),
              const _Link('Yangiliklar', Icons.campaign_outlined, '/admin/news'),
              const _Link('Bildirishnomalar', Icons.notifications_outlined, '/admin/notifications'),
            ],
          ),
        ],
      ),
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

// =======================================================
// TO'LOVLAR VA QARZDORLAR BO'LIMI (YANGI)
// =======================================================
class AdminPayments extends StatefulWidget {
  const AdminPayments({super.key});
  @override
  State<AdminPayments> createState() => _AdminPaymentsState();
}

class _AdminPaymentsState extends State<AdminPayments> {
  List rows = [];
  List students = [];
  bool loading = true;
  String? error;
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  static const List<String> _monthNames = [
    'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'Iyun',
    'Iyul', 'Avgust', 'Sentabr', 'Oktabr', 'Noyabr', 'Dekabr'
  ];

  String get _monthKey => '${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}';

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
      final p = await AppConfig.supabase
          .from('payments')
          .select()
          .eq('month', _monthKey)
          .order('created_at', ascending: false);
      final s = await AppConfig.supabase
          .from('profiles')
          .select('id,first_name,last_name,is_registry')
          .eq('role', 'student');
      if (mounted) {
        setState(() {
          rows = List.from(p);
          students = List.from(s);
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

  void _changeMonth(int delta) {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + delta);
    });
    load();
  }

  Future<void> addPayment() async {
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avval o\'quvchi qo\'shing')),
      );
      return;
    }
    String selectedId = students.first['id'].toString();
    final amountCtrl = TextEditingController(text: '350000');
    final noteCtrl = TextEditingController();
    String status = 'paid';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Yangi to\'lov'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'O\'quvchi'),
                  items: students.map<DropdownMenuItem<String>>((st) {
                    final reg = st['is_registry'] == true ? ' [REESTR]' : '';
                    return DropdownMenuItem(
                      value: st['id'].toString(),
                      child: Text('${st['first_name'] ?? ''} ${st['last_name'] ?? ''}$reg'),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) setD(() => selectedId = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Summa (so\'m)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Holati'),
                  items: const [
                    DropdownMenuItem(value: 'paid', child: Text('To\'langan')),
                    DropdownMenuItem(value: 'unpaid', child: Text('Qarz (to\'lanmagan)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setD(() => status = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Izoh (ixtiyoriy)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(AppStrings.cancel)),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(AppStrings.save)),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final st = students.firstWhere((e) => e['id'].toString() == selectedId);
        await AppConfig.supabase.from('payments').insert({
          'student_id': selectedId,
          'student_name': '${st['first_name'] ?? ''} ${st['last_name'] ?? ''}'.trim(),
          'amount': num.tryParse(amountCtrl.text.trim()) ?? 0,
          'month': _monthKey,
          'status': status,
          'note': noteCtrl.text.trim(),
          'is_registry': st['is_registry'] == true,
        });
        load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthTitle = '${_monthNames[selectedMonth.month - 1]} ${selectedMonth.year}';
    num totalPaid = 0;
    int unpaidCount = 0;
    for (final r in rows) {
      if (r['status'] == 'paid') {
        totalPaid += (r['amount'] is num) ? r['amount'] : num.tryParse('${r['amount']}') ?? 0;
      } else {
        unpaidCount++;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('To\'lovlar va Qarzdorlar')),
      floatingActionButton: FloatingActionButton(onPressed: addPayment, child: const Icon(Icons.add)),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _changeMonth(-1)),
                      Text(monthTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _changeMonth(1)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text('$totalPaid so\'m', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                          const Text('Tushum', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                        ],
                      ),
                      Column(
                        children: [
                          Text('$unpaidCount ta', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                          const Text('Qarzdor', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Xatolik: $error')))
                    : rows.isEmpty
                        ? const Center(child: Text('Bu oyda to\'lovlar yo\'q'))
                        : RefreshIndicator(
                            onRefresh: load,
                            child: ListView.builder(
                              itemCount: rows.length,
                              itemBuilder: (_, i) {
                                final r = rows[i];
                                final paid = r['status'] == 'paid';
                                final isReg = r['is_registry'] == true;
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: ListTile(
                                    leading: Icon(
                                      paid ? Icons.check_circle : Icons.error_outline,
                                      color: paid ? Colors.green : Colors.red,
                                    ),
                                    title: Text(
                                      '${r['student_name'] ?? '—'}${isReg ? ' [REESTR]' : ''}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text('${r['amount']} so\'m${(r['note'] ?? '').toString().isNotEmpty ? ' • ${r['note']}' : ''}'),
                                    trailing: TextButton(
                                      onPressed: () async {
                                        await AppConfig.supabase
                                            .from('payments')
                                            .update({'status': paid ? 'unpaid' : 'paid'})
                                            .eq('id', r['id']);
                                        load();
                                      },
                                      child: Text(paid ? 'To\'langan' : 'Qarz'),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// =======================================================
// O'QUVCHILAR BO'LIMI (ODDIY / REESTR / COINS / QIDIRUV)
// =======================================================
class AdminStudents extends StatefulWidget {
  const AdminStudents({super.key});
  @override
  State<AdminStudents> createState() => _AdminStudentsState();
}

class _AdminStudentsState extends State<AdminStudents> {
  List rows = [];
  bool loading = true;
  String? error;
  String searchQuery = '';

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
    bool isRegistry = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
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
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reestrda turadimi?'),
                  subtitle: Text(isRegistry ? 'Ha, REESTR belgisi chiqadi' : 'Oddiy o\'quvchi'),
                  value: isRegistry,
                  onChanged: (v) => setDialogState(() => isRegistry = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(AppStrings.cancel)),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(AppStrings.save)),
          ],
        ),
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
          'is_registry': isRegistry,
          'coins': 0,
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

  Widget _buildList(List list) {
    if (list.isEmpty) return const Center(child: Text(AppStrings.noData));
    return RefreshIndicator(
      onRefresh: load,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final r = list[i];
          final active = r['is_active'] == true;
          final isReg = r['is_registry'] == true;
          final coins = r['coins'] ?? 0;
          final ageText = r['age'] != null ? ' • ${r['age']} yosh' : '';
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(top: isReg ? 12 : 0),
                  child: ListTile(
                    title: Text(
                      '${r['first_name'] ?? ''} ${r['last_name'] ?? ''}$ageText',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${r['phone'] ?? '—'}  •  ⭐ $coins ball'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '+10 ball',
                          icon: const Icon(Icons.star_outline, color: Colors.amber),
                          onPressed: () async {
                            await AppConfig.supabase
                                .from('profiles')
                                .update({'coins': (coins is int ? coins : 0) + 10})
                                .eq('id', r['id']);
                            load();
                          },
                        ),
                        IconButton(
                          tooltip: isReg ? 'Reestrdan chiqarish' : 'Reestrga qo\'shish',
                          icon: Icon(
                            isReg ? Icons.bookmark_remove : Icons.bookmark_add_outlined,
                            color: isReg ? Colors.deepOrange : Colors.grey,
                          ),
                          onPressed: () async {
                            await AppConfig.supabase
                                .from('profiles')
                                .update({'is_registry': !isReg})
                                .eq('id', r['id']);
                            load();
                          },
                        ),
                        IconButton(
                          tooltip: active ? 'Nofaol qilish' : 'Faollashtirish',
                          icon: Icon(active ? Icons.person_off : Icons.person),
                          onPressed: () async {
                            await AppConfig.supabase
                                .from('profiles')
                                .update({'is_active': !active})
                                .eq('id', r['id']);
                            load();
                          },
                        ),
                        IconButton(
                          tooltip: 'O\'chirish',
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () async {
                            await AppConfig.supabase.from('profiles').delete().eq('id', r['id']);
                            load();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                if (isReg)
                  Positioned(
                    top: 6,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'REESTR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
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

  @override
  Widget build(BuildContext context) {
    final filtered = rows.where((r) {
      if (searchQuery.isEmpty) return true;
      final full = '${r['first_name'] ?? ''} ${r['last_name'] ?? ''} ${r['phone'] ?? ''}'.toLowerCase();
      return full.contains(searchQuery.toLowerCase());
    }).toList();

    final regularStudents = filtered.where((r) => r['is_registry'] != true).toList();
    final registryStudents = filtered.where((r) => r['is_registry'] == true).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.students),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Oddiy (${regularStudents.length})'),
              Tab(text: 'Reestrdagilar (${registryStudents.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(onPressed: add, child: const Icon(Icons.add)),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Ism, familiya yoki telefon qidirish...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (v) => setState(() => searchQuery = v.trim()),
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Xatolik: $error')))
                      : TabBarView(
                          children: [
                            _buildList(regularStudents),
                            _buildList(registryStudents),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// GURUHLAR VA GURUH ICHIGA O'QUVCHI QO'SHISH
// =======================================================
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
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView.builder(
                          itemCount: rows.length,
                          itemBuilder: (_, i) {
                            final g = rows[i];
                            return Card(
                              child: ListTile(
                                title: Text(g['name'] ?? ''),
                                subtitle: Text('Sig\'im: ${g['capacity']}'),
                                trailing: const Icon(Icons.arrow_forward_ios),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdminGroupDetail(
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

class AdminGroupDetail extends StatefulWidget {
  final String groupId;
  final String groupName;
  const AdminGroupDetail({required this.groupId, required this.groupName, super.key});
  @override
  State<AdminGroupDetail> createState() => _AdminGroupDetailState();
}

class _AdminGroupDetailState extends State<AdminGroupDetail> {
  List members = [];
  List allStudents = [];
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
          .select('id,student_id')
          .eq('group_id', widget.groupId);
      final studs = await AppConfig.supabase
          .from('profiles')
          .select('id,first_name,last_name,phone,is_registry,coins')
          .eq('role', 'student');

      final ids = links.map((e) => e['student_id'].toString()).toSet();
      final m = studs.where((s) => ids.contains(s['id'].toString())).toList();

      if (mounted) {
        setState(() {
          allStudents = List.from(studs);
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

  Future<void> addStudent() async {
    final existingIds = members.map((e) => e['id'].toString()).toSet();
    final available = allStudents.where((s) => !existingIds.contains(s['id'].toString())).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Qo\'shish uchun bo\'sh o\'quvchi qolmadi')),
      );
      return;
    }
    String selectedId = available.first['id'].toString();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Guruhga o\'quvchi qo\'shish'),
          content: DropdownButtonFormField<String>(
            value: selectedId,
            isExpanded: true,
            items: available.map<DropdownMenuItem<String>>((st) {
              final reg = st['is_registry'] == true ? ' [REESTR]' : '';
              return DropdownMenuItem(
                value: st['id'].toString(),
                child: Text('${st['first_name'] ?? ''} ${st['last_name'] ?? ''}$reg'),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) setD(() => selectedId = v);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(AppStrings.cancel)),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Qo\'shish')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await AppConfig.supabase.from('group_students').insert({
        'group_id': widget.groupId,
        'student_id': selectedId,
      });
      load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.groupName)),
      floatingActionButton: FloatingActionButton(onPressed: addStudent, child: const Icon(Icons.person_add)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : members.isEmpty
              ? const Center(child: Text('Guruhda hozircha o\'quvchi yo\'q'))
              : ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (_, i) {
                    final r = members[i];
                    final isReg = r['is_registry'] == true;
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Stack(
                        children: [
                          ListTile(
                            title: Text('${r['first_name'] ?? ''} ${r['last_name'] ?? ''}'),
                            subtitle: Text('${r['phone'] ?? '—'}  •  ⭐ ${r['coins'] ?? 0} ball'),
                            trailing: IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                              onPressed: () async {
                                await AppConfig.supabase
                                    .from('group_students')
                                    .delete()
                                    .eq('group_id', widget.groupId)
                                    .eq('student_id', r['id']);
                                load();
                              },
                            ),
                          ),
                          if (isReg)
                            Positioned(
                              top: 6,
                              right: 52,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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

// =======================================================
// ODDIY RO'YXATLAR (O'QITUVCHI / XONA / DAVOMAT / DARS)
// =======================================================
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
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  static const List<String> _monthNames = [
    'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'Iyun',
    'Iyul', 'Avgust', 'Sentabr', 'Oktabr', 'Noyabr', 'Dekabr'
  ];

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
      dynamic query = AppConfig.supabase.from(widget.table).select();
      if (widget.table == 'attendance') {
        final start = DateTime(selectedMonth.year, selectedMonth.month, 1).toIso8601String();
        final end = DateTime(selectedMonth.year, selectedMonth.month + 1, 1).toIso8601String();
        query = query.gte('created_at', start).lt('created_at', end).order('created_at', ascending: false);
      }
      final d = await query;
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

  void _changeMonth(int delta) {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + delta);
    });
    load();
  }

  Future<void> add() async {
    if (widget.table == 'classrooms') {
      final roomCtrl = TextEditingController();
      final capCtrl = TextEditingController(text: '20');
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Yangi xona'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: 'Xona raqami / nomi')),
              const SizedBox(height: 8),
              TextField(controller: capCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sig\'imi')),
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
          await AppConfig.supabase.from('classrooms').insert({
            'room_number': roomCtrl.text.trim(),
            'name': roomCtrl.text.trim(),
            'capacity': int.tryParse(capCtrl.text.trim()) ?? 20,
          });
          load();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
          }
        }
      }
    } else if (widget.table == 'lessons') {
      final titleCtrl = TextEditingController();
      final descCtrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Yangi dars'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Dars nomi')),
              const SizedBox(height: 8),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Tavsifi')),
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
          await AppConfig.supabase.from('lessons').insert({
            'title': titleCtrl.text.trim(),
            'description': descCtrl.text.trim(),
          });
          load();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
          }
        }
      }
    } else if (widget.table == 'teacher_profiles') {
      final firstName = TextEditingController();
      final lastName = TextEditingController();
      final phone = TextEditingController();
      final subject = TextEditingController();
      final loginEmail = TextEditingController();
      final password = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Yangi o\'qituvchi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: firstName, decoration: const InputDecoration(labelText: 'Ism')),
                const SizedBox(height: 8),
                TextField(controller: lastName, decoration: const InputDecoration(labelText: 'Familiya')),
                const SizedBox(height: 8),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon raqami')),
                const SizedBox(height: 8),
                TextField(controller: subject, decoration: const InputDecoration(labelText: 'Fan')),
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
          final req = await client.postUrl(Uri.parse('${AppConfig.supabaseUrl}/auth/v1/signup'));
          req.headers.set('apikey', AppConfig.supabaseAnonKey);
          req.headers.set('Authorization', 'Bearer ${AppConfig.supabaseAnonKey}');
          req.headers.set('Content-Type', 'application/json');
          req.write(jsonEncode({
            'email': email,
            'password': pass,
            'data': {
              'role': 'teacher',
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
            throw Exception('Foydalanuvchi ID olinmadi');
          }
          await AppConfig.supabase.from('profiles').upsert({
            'id': newUserId,
            'role': 'teacher',
            'first_name': firstName.text.trim(),
            'last_name': lastName.text.trim(),
            'phone': phone.text.trim(),
            'is_active': true,
          });
          await AppConfig.supabase.from('teacher_profiles').upsert({
            'id': newUserId,
            'subject': subject.text.trim(),
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('O\'qituvchi qo\'shildi! Login: $email')),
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
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = widget.table == 'classrooms' || widget.table == 'teacher_profiles' || widget.table == 'lessons';
    final isAttendance = widget.table == 'attendance';
    final monthTitle = '${_monthNames[selectedMonth.month - 1]} ${selectedMonth.year}';

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: canAdd ? FloatingActionButton(onPressed: add, child: const Icon(Icons.add)) : null,
      body: Column(
        children: [
          if (isAttendance)
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _changeMonth(-1)),
                    Column(
                      children: [
                        Text(monthTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text('Jami yozuvlar: ${rows.length}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _changeMonth(1)),
                  ],
                ),
              ),
            ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Xatolik: $error')))
                    : rows.isEmpty
                        ? const Center(child: Text(AppStrings.noData))
                        : RefreshIndicator(
                            onRefresh: load,
                            child: ListView.builder(
                              itemCount: rows.length,
                              itemBuilder: (_, i) {
                                final r = rows[i];
                                final dateStr = r['created_at']?.toString().split('T').first ?? '';
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: ListTile(
                                    title: Text(
                                      r['title'] ??
                                          r['name'] ??
                                          r['room_number'] ??
                                          r['subject'] ??
                                          r['status'] ??
                                          r['description'] ??
                                          r['id'].toString(),
                                    ),
                                    subtitle: Text(
                                      r['body'] ?? r['room_number'] ?? (dateStr.isNotEmpty ? 'Sana: $dateStr' : ''),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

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
      final d = await AppConfig.supabase.from(widget.table).select();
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
    final canAdd = widget.table == 'classrooms' || widget.table == 'teacher_profiles';
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: canAdd ? FloatingActionButton(onPressed: add, child: const Icon(Icons.add)) : null,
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
                          title: Text(
                            rows[i]['title'] ??
                                rows[i]['name'] ??
                                rows[i]['room_number'] ??
                                rows[i]['subject'] ??
                                rows[i]['description'] ??
                                rows[i]['id'].toString(),
                          ),
                          subtitle: Text(rows[i]['body'] ?? rows[i]['room_number'] ?? ''),
                        ),
                      ),
                    ),
    );
  }
}

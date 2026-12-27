import 'package:flutter/material.dart';
import '../../core/config.dart';
import '../../core/theme.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  List rooms = [];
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
      final data = await AppConfig.supabase
          .from('chat_rooms')
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          rooms = List.from(data);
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

  Future<void> createGroupDialog() async {
    final nameCtrl = TextEditingController();
    final Set<String> selectedIds = {};

    // Barcha o'qituvchi va o'quvchilarni bazadan olish
    List teachers = [];
    List students = [];
    try {
      final profiles = await AppConfig.supabase
          .from('profiles')
          .select('id,first_name,last_name,role,phone,is_registry');
      for (final p in profiles) {
        if (p['role'] == 'teacher') {
          teachers.add(p);
        } else if (p['role'] == 'student') {
          students.add(p);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Odamlarni yuklashda xato: $e')),
        );
      }
      return;
    }

    if (!mounted) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Yangi guruh ochish'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Guruh nomi',
                    hintText: 'Masalan: Ingliz tili A1',
                    prefixIcon: Icon(Icons.group_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(
                    selectedIds.isEmpty
                        ? 'Odam qo\'shish'
                        : 'Odam qo\'shish (${selectedIds.length} ta tanlandi)',
                  ),
                  onPressed: () async {
                    await showModalBottomSheet(
                      context: ctx,
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                      ),
                      builder: (sheetCtx) => StatefulBuilder(
                        builder: (sheetCtx, setSheet) => DefaultTabController(
                          length: 2,
                          child: SizedBox(
                            height: MediaQuery.of(sheetCtx).size.height * 0.65,
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                const Text(
                                  'Odam qo\'shish',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                TabBar(
                                  tabs: [
                                    Tab(text: 'O\'qituvchilar (${teachers.length})'),
                                    Tab(text: 'O\'quvchilar (${students.length})'),
                                  ],
                                ),
                                Expanded(
                                  child: TabBarView(
                                    children: [
                                      _buildSelectableList(teachers, selectedIds, setSheet),
                                      _buildSelectableList(students, selectedIds, setSheet),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(sheetCtx),
                                      child: Text('Tayyor (${selectedIds.length} ta tanlandi)'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                    setD(() {});
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor qilish'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Guruh nomini kiriting')),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Ochish'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final me = AppConfig.supabase.auth.currentUser?.id;
        final room = await AppConfig.supabase
            .from

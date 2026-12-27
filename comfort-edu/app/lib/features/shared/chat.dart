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
            .from('chat_rooms')
            .insert({
              'name': nameCtrl.text.trim(),
              'created_by': me,
            })
            .select()
            .single();

        final roomId = room['id'].toString();
        final membersToInsert = >[];

        if (me != null) {
          membersToInsert.add({'room_id': roomId, 'user_id': me});
        }
        for (final uid in selectedIds) {
          if (uid != me) {
            membersToInsert.add({'room_id': roomId, 'user_id': uid});
          }
        }
        if (membersToInsert.isNotEmpty) {
          await AppConfig.supabase.from('chat_members').insert(membersToInsert);
        }

        await load();
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatRoomPage(
                roomId: roomId,
                roomName: nameCtrl.text.trim(),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Xatolik: $e')),
          );
        }
      }
    }
  }

  Widget _buildSelectableList(
    List list,
    Set<String> selectedIds,
    void Function(void Function()) setSheet,
  ) {
    if (list.isEmpty) {
      return const Center(child: Text('Ro\'yxat bo\'sh'));
    }
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (_, i) {
        final p = list[i];
        final id = p['id'].toString();
        final name = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
        final isReg = p['is_registry'] == true;
        final checked = selectedIds.contains(id);
        return CheckboxListTile(
          value: checked,
          title: Row(
            children: [
              Expanded(child: Text(name.isEmpty ? 'Nomsiz' : name)),
              if (isReg)
                Container(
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
            ],
          ),
          subtitle: Text(p['phone'] ?? ''),
          onChanged: (v) {
            setSheet(() {
              if (v == true) {
                selectedIds.add(id);
              } else {
                selectedIds.remove(id);
              }
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: createGroupDialog,
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Xatolik: $error'),
                  ),
                )
              : rooms.isEmpty
                  ? const Center(
                      child: Text(
                        'Hozircha guruhlar yo\'q.\nPastdagi + tugmasini bosib yangi guruh oching.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.muted),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: rooms.length,
                        itemBuilder: (_, i) {
                          final r = rooms[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                                child: const Icon(Icons.groups, color: AppTheme.primary),
                              ),
                              title: Text(
                                r['name'] ?? 'Guruh',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text('Yozishish uchun bosing'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatRoomPage(
                                    roomId: r['id'].toString(),
                                    roomName: r['name'] ?? 'Guruh',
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

class ChatRoomPage extends StatefulWidget {
  final String roomId;
  final String roomName;
  const ChatRoomPage({required this.roomId, required this.roomName, super.key});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final msgCtrl = TextEditingController();
  List messages = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  Future<void> loadMessages() async {
    try {
      final data = await AppConfig.supabase
          .from('chat_messages')
          .select()
          .eq('room_id', widget.roomId)
          .order('created_at', ascending: true);
      if (mounted) {
        setState(() {
          messages = List.from(data);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> sendMessage() async {
    final text = msgCtrl.text.trim();
    if (text.isEmpty) return;
    msgCtrl.clear();

    try {
      final user = AppConfig.supabase.auth.currentUser;
      String senderName = 'Foydalanuvchi';
      if (user != null) {
        final prof = await AppConfig.supabase
            .from('profiles')
            .select('first_name,last_name')
            .eq('id', user.id)
            .maybeSingle();
        if (prof != null) {
          final full = '${prof['first_name'] ?? ''} ${prof['last_name'] ?? ''}'.trim();
          if (full.isNotEmpty) senderName = full;
        }
      }

      await AppConfig.supabase.from('chat_messages').insert({
        'room_id': widget.roomId,
        'sender_id': user?.id,
        'sender_name': senderName,
        'text': text,
      });
      await loadMessages();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Yuborishda xato: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = AppConfig.supabase.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: Text(widget.roomName)),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                    ? const Center(
                        child: Text(
                          'Hali xabarlar yo\'q. Birinchi bo\'lib yozing!',
                          style: TextStyle(color: AppTheme.muted),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: loadMessages,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: messages.length,
                          itemBuilder: (_, i) {
                            final m = messages[i];
                            final isMe = m['sender_id'] == myId;
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe ? AppTheme.primary : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                  children: [
                                    if (!isMe)
                                      Text(
                                        m['sender_name'] ?? 'Foydalanuvchi',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    Text(
                                      m['text'] ?? '',
                                      style: TextStyle(
                                        color: isMe ? Colors.white : Colors.black87,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: msgCtrl,
                      decoration: InputDecoration(
                        hintText: 'Xabar yozing...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppTheme.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

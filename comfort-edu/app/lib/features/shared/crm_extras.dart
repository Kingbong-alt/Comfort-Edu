import 'package:flutter/material.dart';
import '../../core/config.dart';
import '../../core/theme.dart';

// =======================================================
// 1. COIN DO'KONI (ADMIN VA O'QUVCHI UCHUN)
// =======================================================
class CoinShopPage extends StatefulWidget {
  final bool isAdmin;
  const CoinShopPage({this.isAdmin = true, super.key});
  @override
  State<CoinShopPage> createState() => _CoinShopPageState();
}

class _CoinShopPageState extends State<CoinShopPage> {
  List items = [];
  List orders = [];
  int myCoins = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final i = await AppConfig.supabase
          .from('shop_items')
          .select()
          .order('price_coins', ascending: true);
      final o = await AppConfig.supabase
          .from('shop_orders')
          .select()
          .order('created_at', ascending: false);

      int coins = 0;
      final me = AppConfig.supabase.auth.currentUser?.id;
      if (me != null) {
        final prof = await AppConfig.supabase
            .from('profiles')
            .select('coins')
            .eq('id', me)
            .maybeSingle();
        coins = (prof?['coins'] is int) ? prof!['coins'] as int : 0;
      }

      if (mounted) {
        setState(() {
          items = List.from(i);
          orders = List.from(o);
          myCoins = coins;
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

  Future<void> addItem() async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '100');
    final stockCtrl = TextEditingController(text: '10');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yangi mahsulot'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nomi')),
            const SizedBox(height: 8),
            TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Narxi (coin)')),
            const SizedBox(height: 8),
            TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Soni')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bekor qilish')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Saqlash')),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await AppConfig.supabase.from('shop_items').insert({
        'title': titleCtrl.text.trim(),
        'price_coins': int.tryParse(priceCtrl.text.trim()) ?? 100,
        'stock': int.tryParse(stockCtrl.text.trim()) ?? 10,
      });
      load();
    }
  }

  Future<void> buyItem(Map item) async {
    final price = (item['price_coins'] is int) ? item['price_coins'] as int : 0;
    final stock = (item['stock'] is int) ? item['stock'] as int : 0;
    if (stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu mahsulot tugagan')));
      return;
    }
    if (myCoins < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Coinlaringiz yetarli emas')));
      return;
    }

    try {
      final me = AppConfig.supabase.auth.currentUser?.id;
      String name = 'O\'quvchi';
      if (me != null) {
        final prof = await AppConfig.supabase
            .from('profiles')
            .select('first_name,last_name')
            .eq('id', me)
            .maybeSingle();
        if (prof != null) {
          final full = '${prof['first_name'] ?? ''} ${prof['last_name'] ?? ''}'.trim();
          if (full.isNotEmpty) name = full;
        }
        await AppConfig.supabase
            .from('profiles')
            .update({'coins': myCoins - price})
            .eq('id', me);
      }

      await AppConfig.supabase
          .from('shop_items')
          .update({'stock': stock - 1})
          .eq('id', item['id']);

      await AppConfig.supabase.from('shop_orders').insert({
        'item_id': item['id'],
        'item_title': item['title'],
        'student_id': me,
        'student_name': name,
        'price_coins': price,
        'status': 'pending',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Xarid qilindi: ${item['title']}'), backgroundColor: Colors.green),
        );
      }
      load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: widget.isAdmin ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Coin do\'koni (⭐ $myCoins)'),
          bottom: widget.isAdmin
              ? const TabBar(tabs: [Tab(text: 'Mahsulotlar'), Tab(text: 'Buyurtmalar')])
              : null,
        ),
        floatingActionButton: widget.isAdmin
            ? FloatingActionButton(onPressed: addItem, child: const Icon(Icons.add))
            : null,
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : widget.isAdmin
                ? TabBarView(children: [_buildItems(), _buildOrders()])
                : _buildItems(),
      ),
    );
  }

  Widget _buildItems() {
    if (items.isEmpty) return const Center(child: Text('Mahsulotlar yo\'q'));
    return RefreshIndicator(
      onRefresh: load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final item = items[i];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.card_giftcard, color: AppTheme.primary)),
              title: Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('⭐ ${item['price_coins']} coin  •  Qoldi: ${item['stock']} ta'),
              trailing: ElevatedButton(
                onPressed: () => buyItem(item),
                child: const Text('Olish'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrders() {
    if (orders.isEmpty) return const Center(child: Text('Buyurtmalar yo\'q'));
    return RefreshIndicator(
      onRefresh: load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: orders.length,
        itemBuilder: (_, i) {
          final o = orders[i];
          final given = o['status'] == 'given';
          return Card(
            child: ListTile(
              title: Text('${o['student_name'] ?? '—'} — ${o['item_title'] ?? ''}'),
              subtitle: Text('⭐ ${o['price_coins']} coin'),
              trailing: TextButton(
                onPressed: () async {
                  await AppConfig.supabase
                      .from('shop_orders')
                      .update({'status': given ? 'pending' : 'given'})
                      .eq('id', o['id']);
                  load();
                },
                child: Text(given ? 'Berildi ✓' : 'Kutilmoqda'),
              ),
            ),
          );
        },
      ),
    );
  }
}

// =======================================================
// 2. YANGI MIJOZLAR (LIDLAR / QABUL BO'LIMI)
// =======================================================
class AdminLeadsPage extends StatefulWidget {
  const AdminLeadsPage({super.key});
  @override
  State<AdminLeadsPage> createState() => _AdminLeadsPageState();
}

class _AdminLeadsPageState extends State<AdminLeadsPage> {
  List leads = [];
  bool loading = true;

  static const _statusLabels = {
    'new': 'Yangi',
    'trial': 'Sinov darsida',
    'enrolled': 'Guruhga qo\'shildi',
    'lost': 'Rad etdi',
  };

  static const _statusColors = {
    'new': Colors.blue,
    'trial': Colors.orange,
    'enrolled': Colors.green,
    'lost': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final d = await AppConfig.supabase
          .from('leads')
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          leads = List.from(d);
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

  Future<void> addLead() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final courseCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yangi lid (qiziqgan mijoz)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Ism va familiya')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon raqam')),
              const SizedBox(height: 8),
              TextField(controller: courseCtrl, decoration: const InputDecoration(labelText: 'Qaysi kursga qiziqdi?')),
              const SizedBox(height: 8),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Izoh')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bekor qilish')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Qo\'shish')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await AppConfig.supabase.from('leads').insert({
        'full_name': nameCtrl.text.trim(),
        'phone': phoneCtrl.text.trim(),
        'course': courseCtrl.text.trim(),
        'note': noteCtrl.text.trim(),
        'status': 'new',
      });
      load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lidlar (Qabul bo\'limi)')),
      floatingActionButton: FloatingActionButton(onPressed: addLead, child: const Icon(Icons.person_add)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : leads.isEmpty
              ? const Center(child: Text('Hozircha lidlar yo\'q'))
              : RefreshIndicator(
                  onRefresh: load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: leads.length,
                    itemBuilder: (_, i) {
                      final l = leads[i];
                      final st = l['status']?.toString() ?? 'new';
                      return Card(
                        child: ListTile(
                          title: Text(l['full_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${l['phone'] ?? '—'} • ${l['course'] ?? '—'}'),
                          trailing: DropdownButton<String>(
                            value: _statusLabels.containsKey(st) ? st : 'new',
                            underline: const SizedBox(),
                            items: _statusLabels.entries
                                .map((e) => DropdownMenuItem(
                                      value: e.key,
                                      child: Text(
                                        e.value,
                                        style: TextStyle(color: _statusColors[e.key], fontWeight: FontWeight.w600),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) async {
                              if (v != null) {
                                await AppConfig.supabase.from('leads').update({'status': v}).eq('id', l['id']);
                                load();
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

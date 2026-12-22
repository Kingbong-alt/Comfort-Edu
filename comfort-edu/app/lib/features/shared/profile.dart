import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';


class ProfilePage extends StatefulWidget { const ProfilePage({super.key});
  @override State<ProfilePage> createState() => _ProfilePageState(); }
class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? profile;
  final first = TextEditingController(), last = TextEditingController(), phone = TextEditingController(), parent = TextEditingController();
  String? message;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final p = await Repo.myProfile(); if (p != null) { first.text = p['first_name'] ?? ''; last.text = p['last_name'] ?? ''; phone.text = p['phone'] ?? ''; parent.text = p['parent_phone'] ?? ''; } if (mounted) setState(() => profile = p); }
  Future<void> save() async { await AppConfig.supabase.from('profiles').update({'first_name': first.text, 'last_name': last.text}).eq('id', Repo.uid); setState(() => message = 'Ma\'lumotlar saqlandi'); }
  Future<void> changePhone(String value, String purpose) async { final res = await AppConfig.supabase.functions.invoke('sms-otp', body: {'action': 'send', 'phone': value, 'purpose': purpose}); if (res.data['ok'] == true && mounted) showDialog(context: context, builder: (_) => OtpDialog(phone: value, purpose: purpose, onDone: load)); }
  Future<void> pickAvatar() async { final x = await ImagePicker().pickImage(source: ImageSource.gallery); if (x == null) return; final bytes = File(x.path).readAsBytesSync(); await AppConfig.supabase.storage.from('avatars').uploadBinary('${Repo.uid}/avatar.jpg', bytes, fileOptions: const FileOptions(upsert: true)); final url = AppConfig.supabase.storage.from('avatars').getPublicUrl('${Repo.uid}/avatar.jpg'); await AppConfig.supabase.from('profiles').update({'avatar_url': url}).eq('id', Repo.uid); load(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text(AppStrings.profile)), body: profile == null ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
    GestureDetector(onTap: pickAvatar, child: ProfileAvatar(url: profile!['avatar_url'])),
    const SizedBox(height: 20),
    TextField(controller: first, decoration: const InputDecoration(labelText: 'Ism')),
    const SizedBox(height: 12),
    TextField(controller: last, decoration: const InputDecoration(labelText: 'Familiya')),
    const SizedBox(height: 12),
    TextField(controller: phone, decoration: const InputDecoration(labelText: 'Shaxsiy telefon', suffixText: 'SMS tasdiqlash')),
    TextButton(onPressed: () => changePhone(phone.text, 'own_phone'), child: const Text('Telefon raqamini tasdiqlash')),
    TextField(controller: parent, decoration: const InputDecoration(labelText: 'Ota-ona telefoni')),
    TextButton(onPressed: () => changePhone(parent.text, 'parent_phone'), child: const Text('Ota-ona raqamini tasdiqlash')),
    if (message != null) Text(message!, style: const TextStyle(color: AppTheme.success)),
    const SizedBox(height: 16),
    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: save, child: const Text(AppStrings.save))),
  ])));
}
class OtpDialog extends StatefulWidget { final String phone, purpose; final VoidCallback onDone; const OtpDialog({required this.phone, required this.purpose, required this.onDone, super.key});
  @override State<OtpDialog> createState() => _OtpDialogState(); }
class _OtpDialogState extends State<OtpDialog> { final code = TextEditingController(); String? error;
  @override Widget build(BuildContext context) => AlertDialog(title: const Text('SMS kodni kiriting'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: code, keyboardType: TextInputType.number, maxLength: 6), if (error != null) Text(error!, style: const TextStyle(color: AppTheme.danger))]), actions: [
    TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
    ElevatedButton(onPressed: () async { try { await AppConfig.supabase.functions.invoke('sms-otp', body: {'action': 'verify', 'phone': widget.phone, 'purpose': widget.purpose, 'code': code.text}); widget.onDone(); if (context.mounted) Navigator.pop(context); } catch (e) { setState(() => error = 'Kod noto\'g\'ri'); } }, child: const Text('Tasdiqlash')),
  ]); }


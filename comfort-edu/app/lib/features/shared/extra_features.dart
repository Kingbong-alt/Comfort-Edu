import 'dart:io';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/config.dart';

// 1. DARK MODE VA TIL SOZLAMALARI
final ValueNotifier<ThemeMode> appThemeNotifier = ValueNotifier(ThemeMode.light);
final ValueNotifier<String> appLangNotifier = ValueNotifier('uz');

class AppSettingsPage extends StatelessWidget {
  const AppSettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: appThemeNotifier,
            builder: (_, mode, __) => SwitchListTile(
              title: const Text('Tungi rejim (Dark Mode)'),
              subtitle: Text(mode == ThemeMode.dark ? 'Yoqilgan' : 'O\'chirilgan'),
              secondary: const Icon(Icons.dark_mode),
              value: mode == ThemeMode.dark,
              onChanged: (v) => appThemeNotifier.value = v ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          const Divider(),
          ValueListenableBuilder<String>(
            valueListenable: appLangNotifier,
            builder: (_, lang, __) => ListTile(
              leading: const Icon(Icons.language),
              title: const Text('Ilova tili'),
              trailing: DropdownButton<String>(
                value: lang,
                items: const [
                  DropdownMenuItem(value: 'uz', child: Text('O\'zbekcha')),
                  DropdownMenuItem(value: 'ru', child: Text('Русский')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (v) {
                  if (v != null) appLangNotifier.value = v;
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 2. EXCEL (CSV) EKSPORT
Future<void> exportToCsv(BuildContext context, String fileName, List<List<dynamic>> rows) async {
  try {
    final csvData = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName.csv');
    await file.writeAsString(csvData);
    await Share.shareXFiles([XFile(file.path)], text: '$fileName hisoboti');
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Eksport xatosi: $e')));
    }
  }
}

// 3. O'QUVCHI QR-KODI
class StudentQrPage extends StatelessWidget {
  final String studentId;
  final String studentName;
  const StudentQrPage({required this.studentId, required this.studentName, super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$studentName — QR')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            QrImageView(data: studentId, version: QrVersions.auto, size: 240, backgroundColor: Colors.white),
            const SizedBox(height: 16),
            Text(studentName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Davomat uchun ushbu QR-kodni ko\'rsating'),
          ],
        ),
      ),
    );
  }
}

// 4. QR-KOD ORQALI DAVOMAT SKANERI
class QrAttendanceScannerPage extends StatefulWidget {
  const QrAttendanceScannerPage({super.key});
  @override
  State<QrAttendanceScannerPage> createState() => _QrAttendanceScannerPageState();
}

class _QrAttendanceScannerPageState extends State<QrAttendanceScannerPage> {
  bool processing = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (processing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() => processing = true);
    try {
      await AppConfig.supabase.from('attendance').insert({
        'student_id': code,
        'status': 'present',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Davomat belgilandi! (Keldi)'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Xatolik: $e')));
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Davomat skaneri')),
      body: MobileScanner(onDetect: _onDetect),
    );
  }
}

// 5. XONA VA VAQT TO'QNASHUVINI TEKSHIRISH
Future<bool> checkRoomConflict({
  required String classroomId,
  required String lessonTime,
}) async {
  try {
    final existing = await AppConfig.supabase
        .from('lessons')
        .select('id,title')
        .eq('classroom_id', classroomId)
        .eq('start_time', lessonTime);
    return existing.isNotEmpty;
  } catch (_) {
    return false;
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

class TelegramService {
  // @BotFather dan olgan tokeningizni shu yerga qo'ying:
  static const String botToken = '9047062516:AAFqUrTG-Ai4sSI0N8ccmIQIDFwMocxdy_M';

  static Future<bool> sendMessage({
    required String? chatId,
    required String text,
  }) async {
    if (chatId == null || chatId.trim().isEmpty) return false;
    if (botToken == '9047062516:AAFqUrTG-Ai4sSI0N8ccmIQIDFwMocxdy_M') return false;

    try {
      final url = Uri.parse('https://api.telegram.org/bot$botToken/sendMessage');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'chat_id': chatId.trim(),
          'text': text,
          'parse_mode': 'HTML',
        }),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Davomat bo'yicha ota-onaga avtomatik xabar
  static Future<void> notifyAbsent({
    required String? chatId,
    required String studentName,
    required String groupName,
  }) async {
    final msg = '⚠️ <b>Comfort Edu — Davomat</b>\n\n'
        'Hurmatli ota-ona, farzandingiz <b>$studentName</b> bugun '
        '<b>$groupName</b> darsiga <b>kelmadi</b>.';
    await sendMessage(chatId: chatId, text: msg);
  }

  /// To'lov eslatmasi
  static Future<void> notifyDebt({
    required String? chatId,
    required String studentName,
    required String monthLabel,
  }) async {
    final msg = '💳 <b>Comfort Edu — To\'lov eslatmasi</b>\n\n'
        'Hurmatli ota-ona, <b>$studentName</b> uchun '
        '<b>$monthLabel</b> oyi to\'lovini amalga oshirishingizni so\'raymiz.';
    await sendMessage(chatId: chatId, text: msg);
  }
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// التخزين على الجهاز. مفيش أي باسورد راوتر بيتخزن في التطبيق:
/// القياس والفحص مش محتاجينه، وصفحة الراوتر المستخدم بيسجّل فيها بنفسه.
///
/// المكتبة الآمنة موجودة في النسخة دي لغرض واحد: مسح أي بيانات دخول
/// اتخزنت في نسخة قديمة (build-4 وأقدم) مرة واحدة.
class Store {
  static const _secure = FlutterSecureStorage();
  static const _purgeFlag = 'legacy_creds_purged_v1';

  /// مسح أي بيانات دخول قديمة من التخزين الآمن. بتتنفّذ مرة واحدة بس.
  static Future<void> purgeLegacyCredentials() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_purgeFlag) == true) return;
    try {
      await _secure.deleteAll();
    } catch (_) {
      // لو فشل المسح، بنحاول تاني في التشغيل الجاي.
      return;
    }
    await p.setBool(_purgeFlag, true);
  }

  static Future<String?> get(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(key);
  }

  static Future<void> set(String key, String value) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, value);
  }

  static Future<void> remove(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(key);
  }
}

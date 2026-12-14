import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// كل حاجة بتتخزن على الجهاز: بيانات الدخول في التخزين الآمن (Keystore/Keychain)،
/// والإعدادات والقياسات في SharedPreferences. مفيش أي إرسال لأي سيرفر.
class Store {
  // افتراضيًا المكتبة بتشفّر بمفتاح جوه Android Keystore وتحفظ النص المشفّر
  // في SharedPreferences — من غير ما نحتاج API 23 ولا إعدادات إضافية.
  static const _secure = FlutterSecureStorage();

  static String _key(String host) => 'cred_$host';

  static Future<void> saveCreds(String host, String user, String pass) async {
    await _secure.write(key: _key(host), value: jsonEncode({'u': user, 'p': pass}));
  }

  static Future<Map<String, String>?> loadCreds(String host) async {
    final v = await _secure.read(key: _key(host));
    if (v == null || v.isEmpty) return null;
    try {
      final m = jsonDecode(v) as Map<String, dynamic>;
      return {'u': (m['u'] ?? '') as String, 'p': (m['p'] ?? '') as String};
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasCreds(String host) async {
    final v = await _secure.read(key: _key(host));
    return v != null && v.isNotEmpty;
  }

  static Future<void> clearCreds(String host) => _secure.delete(key: _key(host));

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

import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:8080';
    if (kReleaseMode) return 'https://lingua-mastery-api.onrender.com';
    return 'http://10.0.2.2:8080'; // debug：連本機後端
  }

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static bool _handlingUnauthorized = false;

  static Future<void> _handleUnauthorized() async {
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('email');
      await navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
    } finally {
      _handlingUnauthorized = false;
    }
  }

  static const _timeout = Duration(seconds: 30);

  // 驗證相關端點不觸發自動登出（401 代表帳密錯誤，非 session 過期）
  static bool _shouldHandleUnauthorized(String path) =>
      !path.startsWith('/api/auth');

  static Future<http.Response> _send(
      String path, Future<http.Response> Function(Uri uri, Map<String, String> headers) request) async {
    final token = await getToken();
    final res = await request(Uri.parse('$baseUrl$path'), {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    }).timeout(_timeout);
    // 送出後如果已經登出、換帳號或改了密碼，這個舊請求的結果就不能影響現在的登入
    if (await getToken() != token) return res;
    final newToken = res.headers['x-new-token'];
    if (newToken != null) {
      // 持續使用時，伺服器會換發新 token，存起來就不會被登出
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', newToken);
    }
    if (res.statusCode == 401 && _shouldHandleUnauthorized(path)) {
      _handleUnauthorized();
    }
    return res;
  }

  static Future<http.Response> get(String path) =>
      _send(path, (uri, headers) => http.get(uri, headers: headers));

  static Future<http.Response> post(String path, Map<String, dynamic> body) =>
      _send(path, (uri, headers) => http.post(uri, headers: headers, body: jsonEncode(body)));

  static Future<http.Response> put(String path, Map<String, dynamic> body) =>
      _send(path, (uri, headers) => http.put(uri, headers: headers, body: jsonEncode(body)));

  static Future<http.Response> delete(String path) =>
      _send(path, (uri, headers) => http.delete(uri, headers: headers));
}

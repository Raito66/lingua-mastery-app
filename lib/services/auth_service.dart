import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class ProfileData {
  final String email;
  final String? displayName;
  final int dailyNewGoal; // 每本單字本每天要學幾個新單字

  ProfileData({required this.email, this.displayName, this.dailyNewGoal = 10});

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    return ProfileData(
      email: json['email'] as String,
      displayName: json['displayName'] as String?,
      dailyNewGoal: (json['dailyNewGoal'] as int?) ?? 10,
    );
  }
}

class AuthService {
  static Future<bool> login(String email, String password) async {
    final res = await ApiService.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('email', data['email']);
      return true;
    }
    return false;
  }

  /// null = 登入成功並已存 token；'EMAIL_NOT_VERIFIED' = 未驗證；其他字串 = 錯誤
  static Future<String?> loginWithMessage(String email, String password) async {
    final res = await ApiService.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('email', data['email']);
      return null;
    }
    if (res.statusCode == 400 || res.statusCode == 401) return 'Email 或密碼錯誤';
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? '登入失敗，請稍後再試';
  }

  /// null = 成功（需驗證信），字串 = 錯誤訊息
  static Future<String?> register(String email, String password, String displayName) async {
    final res = await ApiService.post('/api/auth/register', {
      'email': email,
      'password': password,
      'displayName': displayName,
    });
    if (res.statusCode == 200) return null;
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? '註冊失敗';
  }

  /// 回傳 'EMAIL_NOT_VERIFIED' 表示未驗證，null 表示其他錯誤
  static Future<String?> loginErrorMessage(String email, String password) async {
    final res = await ApiService.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    if (res.statusCode == 200) return 'OK';
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? 'ERROR';
  }

  static Future<String?> forgotPassword(String email) async {
    final res = await ApiService.post('/api/auth/forgot-password', {'email': email});
    if (res.statusCode == 200) return null;
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? '發生錯誤';
  }

  static Future<String?> resetPassword(String token, String password) async {
    final res = await ApiService.post('/api/auth/reset-password', {
      'token': token,
      'password': password,
    });
    if (res.statusCode == 200) return null;
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? '重設失敗';
  }

  static Future<String?> resendVerification(String email) async {
    final res = await ApiService.post('/api/auth/resend-verification', {'email': email});
    if (res.statusCode == 200) return null;
    final data = res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
    return data['message'] as String? ?? '發生錯誤';
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    _loggingOutOthers = null; // 換帳號後不能沿用上一個帳號的請求
    await prefs.remove('email');
  }

  static Future<bool> isLoggedIn() async {
    final token = await ApiService.getToken();
    return token != null;
  }

  static Future<ProfileData> getProfile() async {
    final res = await ApiService.get('/api/profile');
    if (res.statusCode == 200) {
      return ProfileData.fromJson(jsonDecode(res.body));
    }
    throw Exception('載入個人資料失敗 (${res.statusCode})');
  }

  /// null = 成功，字串 = 錯誤訊息
  static Future<String?> updateProfile(String displayName) async {
    try {
      final res = await ApiService.put('/api/profile', {'displayName': displayName});
      if (res.statusCode == 200) return null;
      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};
      return data['message'] as String? ?? '更新失敗';
    } catch (_) {
      return '儲存失敗，請稍後再試';
    }
  }

  static Future<bool> updateDailyGoal(int goal) async {
    try {
      final res = await ApiService.put('/api/profile/daily-goal', {'dailyNewGoal': goal});
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// 改密碼或登出其他裝置後，之前的登入都會失效，這台換成回傳的新 token 繼續
  static Future<void> _keepSignedIn(String responseBody, {required String? account}) async {
    final prefs = await SharedPreferences.getInstance();
    // 等待時如果已經登出或換了帳號，就不能再變回原本的登入
    if (prefs.getString('token') == null || prefs.getString('email') != account) return;
    await prefs.setString('token', jsonDecode(responseBody)['token']);
  }

  static Future<String?> _currentAccount() async =>
      (await SharedPreferences.getInstance()).getString('email');

  /// null = 成功，字串 = 錯誤訊息
  static Future<String?> changePassword(String currentPassword, String newPassword) async {
    try {
      final account = await _currentAccount();
      final res = await ApiService.put('/api/profile/password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      if (res.statusCode == 200) {
        await _keepSignedIn(res.body, account: account);
        return null;
      }
      final data = res.body.isNotEmpty ? jsonDecode(res.body) : {};
      return data['message'] as String? ?? '更改失敗';
    } catch (_) {
      return '更新失敗，請稍後再試';
    }
  }

  static Future<bool>? _loggingOutOthers;

  /// 連按時共用同一次請求；送兩次的話，第二次會用到剛失效的 token，連這台也被登出
  static Future<bool> logoutOthers() =>
      _loggingOutOthers ??= _logoutOthers().whenComplete(() => _loggingOutOthers = null);

  static Future<bool> _logoutOthers() async {
    try {
      final account = await _currentAccount();
      final res = await ApiService.post('/api/profile/logout-others', {});
      if (res.statusCode != 200) return false;
      await _keepSignedIn(res.body, account: account);
      return true;
    } catch (_) {
      return false;
    }
  }
}

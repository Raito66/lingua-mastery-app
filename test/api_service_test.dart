import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lingua_mastery/services/api_service.dart';
import 'package:lingua_mastery/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'token': 'old', 'email': 'me@example.test'});
    prefs = await SharedPreferences.getInstance();
  });

  Future<T> withServer<T>(Future<T> Function() body, Future<http.Response> Function(http.Request) reply) =>
      http.runWithClient(body, () => MockClient(reply));

  test('伺服器換發的 token 會存起來，下次請求就用新的', () async {
    final sent = <String?>[];
    await withServer(() async {
      await ApiService.get('/api/books');
      await ApiService.get('/api/books');
    }, (req) async {
      sent.add(req.headers['Authorization']);
      return http.Response('[]', 200, headers: {if (sent.length == 1) 'x-new-token': 'new'});
    });
    expect(sent, ['Bearer old', 'Bearer new']);
  });

  test('請求還沒回來就登出，不會又變回登入', () async {
    await withServer(() => ApiService.get('/api/books'), (req) async {
      await AuthService.logout();
      return http.Response('[]', 200, headers: {'x-new-token': 'new'});
    });
    expect(prefs.getString('token'), isNull);
  });

  test('舊 token 失效時，不會清掉剛換好的登入；目前的 token 失效才登出', () async {
    await withServer(() => ApiService.get('/api/books'), (_) async {
      await prefs.setString('token', 'after-password-change');
      return http.Response('', 401);
    });
    expect(prefs.getString('token'), 'after-password-change');

    await withServer(() => ApiService.get('/api/books'), (_) async => http.Response('', 401));
    await pumpEventQueue();
    expect(prefs.getString('token'), isNull);
  });

  test('連按登出其他裝置只送一次', () async {
    var requests = 0;
    final results = await withServer(
        () => Future.wait([AuthService.logoutOthers(), AuthService.logoutOthers()]), (_) async {
      requests++;
      return http.Response('{"token":"mine"}', 200);
    });
    expect(results, [true, true]);
    expect(requests, 1);
    expect(prefs.getString('token'), 'mine');
  });

  for (final (name, send) in [
    ('登出其他裝置', AuthService.logoutOthers),
    ('改密碼', () => AuthService.changePassword('OldPassw0rd', 'NewPassw0rd')),
  ]) {
    test('$name：等待時登出或換了帳號，不會變回原本的登入', () async {
      await withServer(send, (_) async {
        await prefs.setString('token', 'other');
        await prefs.setString('email', 'other@example.test');
        return http.Response('{"token":"mine"}', 200);
      });
      expect(prefs.getString('token'), 'other');

      await withServer(send, (_) async {
        await AuthService.logout();
        return http.Response('{"token":"mine"}', 200);
      });
      expect(prefs.getString('token'), isNull);
    });
  }

  test('登出其他裝置後，這台換成新的 token；失敗時維持原本的', () async {
    expect(await withServer(AuthService.logoutOthers, (_) async => http.Response('error', 500)), isFalse);
    expect(prefs.getString('token'), 'old');

    // 同一個回應可能也帶著換發的 token，但那是用舊版本產生的，已經失效
    expect(
        await withServer(AuthService.logoutOthers,
            (_) async => http.Response('{"token":"mine"}', 200, headers: {'x-new-token': 'stale'})),
        isTrue);
    expect(prefs.getString('token'), 'mine');
  });
}

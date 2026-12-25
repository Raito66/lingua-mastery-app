import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lingua_mastery/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<String> requests;

  /// 打開會員專區並按「登出其他裝置」，伺服器對登出請求回 [status]
  Future<void> openDialog(WidgetTester tester, int status, Future<void> Function() body) {
    SharedPreferences.setMockInitialValues({'token': 'old'});
    requests = [];
    return http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('登出其他裝置'));
      await tester.tap(find.text('登出其他裝置'));
      await tester.pumpAndSettle();
      await body();
    }, () => MockClient((req) async {
      requests.add('${req.method} ${req.url.path}');
      return req.method == 'GET'
          ? http.Response('{"email":"me@example.test","displayName":"Me","dailyNewGoal":10}', 200)
          : http.Response('{"token":"new"}', status);
    }));
  }

  Future<String?> savedToken() async => (await SharedPreferences.getInstance()).getString('token');

  testWidgets('登出其他裝置：確認後這台換成新的 token', (tester) async {
    await openDialog(tester, 200, () async {
      await tester.tap(find.text('確認登出'));
      await tester.pumpAndSettle();
      expect(find.text('其他裝置都已登出'), findsOneWidget);
      expect(await savedToken(), 'new');
    });
  });

  testWidgets('登出其他裝置：按取消不會送出', (tester) async {
    await openDialog(tester, 200, () async {
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(requests, ['GET /api/profile']);
    });
  });

  testWidgets('登出其他裝置：失敗時顯示訊息，維持原本的登入', (tester) async {
    await openDialog(tester, 500, () async {
      await tester.tap(find.text('確認登出'));
      await tester.pumpAndSettle();
      expect(find.text('登出失敗，請稍後再試'), findsOneWidget);
      expect(await savedToken(), 'old');
    });
  });
}

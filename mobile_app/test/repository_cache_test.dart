import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:academic_student_companion/core/errors.dart';
import 'package:academic_student_companion/data/academic_repository.dart';
import 'package:academic_student_companion/data/api_client.dart';
import 'package:academic_student_companion/data/local_cache_store.dart';
import 'package:academic_student_companion/data/secure_token_store.dart';
import 'package:academic_student_companion/models/attendance_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AttendanceSummary math & zero-session state', () {
    test('calculates 8/10 as 80% and handles 0/0 safely without NaN', () {
      const normal = AttendanceSummary(
        userId: 'stu_001',
        courseCode: 'CS101',
        courseTitle: 'Intro to Programming',
        attendedSessions: 8,
        totalSessions: 10,
      );
      expect(normal.hasNoSessions, isFalse);
      expect(normal.percentage, 80.0);
      expect(normal.formattedPercentage, '80%');

      const zero = AttendanceSummary(
        userId: 'stu_001',
        courseCode: 'MA105',
        courseTitle: 'Discrete Mathematics',
        attendedSessions: 0,
        totalSessions: 0,
      );
      expect(zero.hasNoSessions, isTrue);
      expect(zero.percentage, isNull);
      expect(zero.formattedPercentage, 'No sessions yet');
    });
  });

  group('Repository offline cache policy & per-user isolation', () {
    test('AC-01: initial offline launch without cache throws instead of fabricating records', () async {
      final prefs = await SharedPreferences.getInstance();
      final mockHttp = MockClient((_) async {
        throw const SocketException('Network unreachable');
      });
      final repo = AcademicRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:3001', httpClient: mockHttp),
        tokenStore: InMemoryTokenStore(),
        cacheStore: LocalCacheStore(prefs),
      );

      await expectLater(
        () => repo.getTimetable(
          userId: 'stu_001',
          token: 'tok_a',
          dateIso: '2026-12-12',
        ),
        throwsA(isA<OfflineException>()),
      );
    });

    test('AC-01 & atomic write: offline returns valid cache and failed refresh never overwrites cache', () async {
      final prefs = await SharedPreferences.getInstance();
      var online = true;
      var failWithTimeout = false;

      final mockHttp = MockClient((request) async {
        if (!online) throw const SocketException('Offline');
        if (failWithTimeout) throw TimeoutException('Simulated timeout');
        return http.Response(
          jsonEncode({
            'userId': 'stu_001',
            'date': '2026-12-12',
            'entries': [
              {
                'entryId': 'tt_1',
                'userId': 'stu_001',
                'courseCode': 'CS101',
                'courseTitle': 'Intro to Programming',
                'localDisplayDate': '2026-12-12',
                'startTime': '09:00',
                'endTime': '10:30',
                'location': 'Room 204',
                'instructor': 'Dr. Nimal',
              }
            ],
          }),
          200,
        );
      });

      final repo = AcademicRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:3001', httpClient: mockHttp),
        tokenStore: InMemoryTokenStore(),
        cacheStore: LocalCacheStore(prefs),
      );

      // 1. Live fetch populates cache
      final live = await repo.getTimetable(
        userId: 'stu_001',
        token: 'tok_a',
        dateIso: '2026-12-12',
      );
      expect(live.isFromCache, isFalse);
      expect(live.data.length, 1);

      // 2. Offline returns cached timetable with honest flag
      online = false;
      final cached = await repo.getTimetable(
        userId: 'stu_001',
        token: 'tok_a',
        dateIso: '2026-12-12',
      );
      expect(cached.isFromCache, isTrue);
      expect(cached.data.single.courseCode, 'CS101');
      expect(cached.refreshWarning, isNotNull);

      // 3. Timeout refresh also preserves valid cache
      online = true;
      failWithTimeout = true;
      final afterTimeout = await repo.getTimetable(
        userId: 'stu_001',
        token: 'tok_a',
        dateIso: '2026-12-12',
      );
      expect(afterTimeout.isFromCache, isTrue);
      expect(afterTimeout.data.single.courseCode, 'CS101');
    });

    test('AC-02: logout clears token and per-user cache; second user cannot read first user cache', () async {
      final prefs = await SharedPreferences.getInstance();
      final cacheStore = LocalCacheStore(prefs);
      final tokenStore = InMemoryTokenStore();

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/login') {
          return http.Response(
            jsonEncode({
              'token': 'tok_student1',
              'user': {
                'userId': 'stu_001',
                'email': 'it24100076@gmail.com',
                'fullName': 'Jathusagini',
                'studentCode': 'IT24100076',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/me/attendance') {
          return http.Response(
            jsonEncode({
              'userId': 'stu_001',
              'attendance': [
                {
                  'userId': 'stu_001',
                  'courseCode': 'CS101',
                  'courseTitle': 'Intro to Programming',
                  'attendedSessions': 8,
                  'totalSessions': 10,
                }
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final repo = AcademicRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:3001', httpClient: mockHttp),
        tokenStore: tokenStore,
        cacheStore: cacheStore,
      );

      final session = await repo.login(
        email: 'it24100076@gmail.com',
        password: '200377800095',
      );
      await repo.getAttendance(userId: session.user.userId, token: session.token);

      expect(cacheStore.hasAnyCacheForUser('stu_001'), isTrue);
      expect(cacheStore.readAttendance('stu_002'), isNull);

      await repo.logout(userId: 'stu_001', token: session.token);
      expect(await tokenStore.readToken(), isNull);
      expect(await tokenStore.readUser(), isNull);
      expect(cacheStore.hasAnyCacheForUser('stu_001'), isFalse);
    });
  });
}

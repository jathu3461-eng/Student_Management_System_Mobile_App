import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:academic_student_companion/core/date_utils.dart';
import 'package:academic_student_companion/data/academic_repository.dart';
import 'package:academic_student_companion/data/api_client.dart';
import 'package:academic_student_companion/data/local_cache_store.dart';
import 'package:academic_student_companion/data/secure_token_store.dart';
import 'package:academic_student_companion/main.dart';
import 'package:academic_student_companion/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackend {
  bool offline = false;
  bool force401 = false;
  bool forceTimeout = false;

  late final String today = AppDateUtils.toIsoDate(AppDateUtils.today());
  late final String emptyDay =
      AppDateUtils.toIsoDate(AppDateUtils.today().add(const Duration(days: 2)));

  http.Client createClient() {
    return MockClient((request) async {
      if (offline) throw const SocketException('Airplane mode');
      if (forceTimeout) throw TimeoutException('Request timeout');

      final path = request.url.path;

      if (path == '/login') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final email = body['email'] as String;
        final pass = body['password'] as String;
        if (email == 'it24100076@gmail.com' && pass == '200377800095') {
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
        if (email == 'it24100077@gmail.com' && pass == '200377800096') {
          return http.Response(
            jsonEncode({
              'token': 'tok_student2',
              'user': {
                'userId': 'stu_002',
                'email': 'it24100077@gmail.com',
                'fullName': 'Thanusagini',
                'studentCode': 'IT24100077',
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'message': 'Invalid email or password.'}),
          401,
        );
      }

      if (force401) {
        return http.Response(
          jsonEncode({'message': 'Your session expired. Please sign in again.'}),
          401,
        );
      }

      final auth = request.headers['Authorization'] ?? '';
      final isStudent1 = auth == 'Bearer tok_student1';
      final isStudent2 = auth == 'Bearer tok_student2';
      if (!isStudent1 && !isStudent2) {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      }

      if (path == '/logout') {
        return http.Response(jsonEncode({'ok': true}), 200);
      }

      if (path == '/me/courses') {
        final courses = isStudent1
            ? [
                {
                  'courseCode': 'CS101',
                  'title': 'Introduction to Programming',
                  'instructor': 'Dr. Nimal Fernando',
                  'credits': 3,
                  'description': 'Foundational programming.',
                },
                {
                  'courseCode': 'CS102',
                  'title': 'Data Structures & Algorithms',
                  'instructor': 'Prof. Kavitha Raj',
                  'credits': 4,
                  'description': 'Core data structures.',
                },
                {
                  'courseCode': 'MA105',
                  'title': 'Discrete Mathematics',
                  'instructor': 'Dr. Ruwan Jayasinghe',
                  'credits': 3,
                  'description': 'Logic and graphs.',
                },
              ]
            : [
                {
                  'courseCode': 'BUS201',
                  'title': 'Financial Accounting',
                  'instructor': 'Ms. Dilani Perera',
                  'credits': 3,
                  'description': 'Accounting fundamentals.',
                },
              ];
        return http.Response(jsonEncode({'courses': courses}), 200);
      }

      if (path == '/me/timetable') {
        final date = request.url.queryParameters['date'] ?? today;
        if (date == emptyDay) {
          return http.Response(jsonEncode({'entries': []}), 200);
        }
        final entries = isStudent1
            ? [
                {
                  'entryId': 'tt_a_1',
                  'userId': 'stu_001',
                  'courseCode': 'CS101',
                  'courseTitle': 'Introduction to Programming',
                  'localDisplayDate': date,
                  'startTime': '09:00',
                  'endTime': '10:30',
                  'location': 'Engineering Block - Room 204',
                  'instructor': 'Dr. Nimal Fernando',
                },
              ]
            : [
                {
                  'entryId': 'tt_k_1',
                  'userId': 'stu_002',
                  'courseCode': 'BUS201',
                  'courseTitle': 'Financial Accounting',
                  'localDisplayDate': date,
                  'startTime': '08:30',
                  'endTime': '10:00',
                  'location': 'Business Wing - Room 301',
                  'instructor': 'Ms. Dilani Perera',
                },
              ];
        return http.Response(jsonEncode({'entries': entries}), 200);
      }

      if (path == '/me/attendance') {
        final attendance = isStudent1
            ? [
                {
                  'userId': 'stu_001',
                  'courseCode': 'CS101',
                  'courseTitle': 'Introduction to Programming',
                  'attendedSessions': 8,
                  'totalSessions': 10,
                },
                {
                  'userId': 'stu_001',
                  'courseCode': 'MA105',
                  'courseTitle': 'Discrete Mathematics',
                  'attendedSessions': 0,
                  'totalSessions': 0,
                },
              ]
            : [
                {
                  'userId': 'stu_002',
                  'courseCode': 'BUS201',
                  'courseTitle': 'Financial Accounting',
                  'attendedSessions': 6,
                  'totalSessions': 8,
                },
              ];
        return http.Response(jsonEncode({'attendance': attendance}), 200);
      }

      return http.Response('Not found', 404);
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<AppController> buildController(_FakeBackend backend) async {
    final prefs = await SharedPreferences.getInstance();
    final repo = AcademicRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:3001',
        httpClient: backend.createClient(),
      ),
      tokenStore: InMemoryTokenStore(),
      cacheStore: LocalCacheStore(prefs),
    );
    return AppController(repository: repo);
  }

  testWidgets('Core workflow + search + empty day + attendance 8/10 & 0/0', (tester) async {
    final backend = _FakeBackend();
    final controller = await buildController(backend);

    await tester.pumpWidget(AcademicCompanionApp(controller: controller));
    await tester.pumpAndSettle();

    // Sign in as Jathusagini
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'it24100076@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '200377800095',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    // Home shows Jathusagini's name, 3 courses, and today's class
    expect(find.text('Jathusagini'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('CS101'), findsWidgets);

    // Navigate to Courses & search
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('courses_search_field')), 'Discrete');
    await tester.pumpAndSettle();
    expect(find.text('Discrete Mathematics'), findsOneWidget);
    expect(find.text('Introduction to Programming'), findsNothing);

    // Navigate to Timetable & select empty day (+2 Days)
    await tester.tap(find.text('Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timetable_chip_empty_day')));
    await tester.pumpAndSettle();
    expect(find.text('No classes scheduled'), findsOneWidget);

    // Navigate to Attendance & verify 8/10 (80%) and 0/0 (No sessions yet)
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('No sessions yet'), findsOneWidget);
  });

  testWidgets('AC-01, AC-02 & AC-03: offline banner, 401 recovery, and zero-leak account switch', (tester) async {
    final backend = _FakeBackend();
    final controller = await buildController(backend);

    await tester.pumpWidget(AcademicCompanionApp(controller: controller));
    await tester.pumpAndSettle();

    // Login Jathusagini online
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'it24100076@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '200377800095',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Jathusagini'), findsOneWidget);

    // AC-01: Switch offline and refresh -> cached data + offline indicator shown
    backend.offline = true;
    await tester.tap(find.byKey(const Key('appbar_refresh_button')));
    await tester.pumpAndSettle();
    expect(find.text('Offline • Showing cached data'), findsOneWidget);
    expect(find.textContaining('Last updated:'), findsOneWidget);

    // AC-03: Come back online with expired session (401) -> recoverable sign-in screen
    backend.offline = false;
    backend.force401 = true;
    await tester.tap(find.byKey(const Key('appbar_refresh_button')));
    await tester.pumpAndSettle();
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.textContaining('session expired'), findsOneWidget);

    // AC-02: Login as Thanusagini -> zero Jathusagini data present
    backend.force401 = false;
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'it24100077@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '200377800096',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Thanusagini'), findsOneWidget);
    expect(find.text('Jathusagini'), findsNothing);
    expect(find.textContaining('CS101'), findsNothing);
    expect(find.textContaining('BUS201'), findsWidgets);
  });

  testWidgets('Responsive layout check on compact phone (360x640) and tablet (800x1280)', (tester) async {
    final backend = _FakeBackend();
    final controller = await buildController(backend);

    // Compact screen: 360 x 640
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AcademicCompanionApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'it24100076@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '200377800095',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Large screen / Tablet: 800 x 1280
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Lifecycle: kill/relaunch while offline preserves cached state, reconnect refreshes, and timeout recovers safely',
      (tester) async {
    final backend = _FakeBackend();
    final prefs = await SharedPreferences.getInstance();
    final sharedTokenStore = InMemoryTokenStore();
    final sharedCacheStore = LocalCacheStore(prefs);

    AppController makeFreshController() {
      return AppController(
        repository: AcademicRepository(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:3001',
            httpClient: backend.createClient(),
          ),
          tokenStore: sharedTokenStore,
          cacheStore: sharedCacheStore,
        ),
      );
    }

    // 1. First launch: sign in as Jathusagini online and populate cache
    final firstController = makeFreshController();
    await tester.pumpWidget(AcademicCompanionApp(controller: firstController));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'it24100076@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '200377800095',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Jathusagini'), findsOneWidget);
    expect(find.text('Offline • Showing cached data'), findsNothing);

    // 2. Simulate OS process kill & relaunch while device is in Airplane Mode
    backend.offline = true;
    final relaunchedController = makeFreshController();
    await tester.pumpWidget(
      AcademicCompanionApp(
        key: const ValueKey('relaunched_app'),
        controller: relaunchedController,
      ),
    );
    await tester.pumpAndSettle();

    // Session & cached data survive restart with honest offline indicator
    expect(find.text('Jathusagini'), findsOneWidget);
    expect(find.text('Offline • Showing cached data'), findsOneWidget);
    expect(find.textContaining('Last updated:'), findsOneWidget);

    // 3. Reconnect network and refresh -> offline banner clears
    backend.offline = false;
    await tester.tap(find.byKey(const Key('appbar_refresh_button')));
    await tester.pumpAndSettle();
    expect(find.text('Offline • Showing cached data'), findsNothing);
    expect(find.textContaining('CS101'), findsWidgets);

    // 4. Deterministic timeout during refresh -> no crash, valid cache preserved
    backend.forceTimeout = true;
    await tester.tap(find.byKey(const Key('appbar_refresh_button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Offline • Showing cached data'), findsOneWidget);
    expect(find.textContaining('CS101'), findsWidgets);
  });
}

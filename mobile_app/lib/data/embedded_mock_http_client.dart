import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/date_utils.dart';

/// In-app mock HTTP client that mirrors `mock-server` fixtures so a standalone
/// APK can run directly on an Android device without a separate PC server.
///
/// Activated only when `AppConfig.useEmbeddedMock` is enabled at build time
/// via `--dart-define=USE_EMBEDDED_MOCK=true`.
class EmbeddedMockHttpClient extends http.BaseClient {
  EmbeddedMockHttpClient();

  static const _tokenPrefix = 'embedded-token-';

  final Set<String> _revokedTokens = <String>{};

  static const List<Map<String, String>> _users = [
    {
      'userId': 'stu_001',
      'email': 'it24100076@gmail.com',
      'password': '200377800095',
      'fullName': 'Jathusagini',
      'studentCode': 'IT24100076',
    },
    {
      'userId': 'stu_002',
      'email': 'it24100077@gmail.com',
      'password': '200377800096',
      'fullName': 'Thanusagini',
      'studentCode': 'IT24100077',
    },
  ];

  static const Map<String, List<Map<String, Object>>> _coursesByUser = {
    'stu_001': [
      {
        'courseCode': 'CS101',
        'title': 'Introduction to Programming',
        'instructor': 'Dr. Nimal Fernando',
        'credits': 3,
        'description':
            'Foundational algorithms, control flow, data types, and structured problem solving.',
      },
      {
        'courseCode': 'CS102',
        'title': 'Data Structures & Algorithms',
        'instructor': 'Prof. Kavitha Raj',
        'credits': 4,
        'description':
            'Linear and non-linear data structures, recursion, sorting, and complexity analysis.',
      },
      {
        'courseCode': 'MA105',
        'title': 'Discrete Mathematics',
        'instructor': 'Dr. Ruwan Jayasinghe',
        'credits': 3,
        'description':
            'Propositional logic, set theory, combinatorics, relations, and graph theory.',
      },
    ],
    'stu_002': [
      {
        'courseCode': 'BUS201',
        'title': 'Financial Accounting',
        'instructor': 'Ms. Dilani Perera',
        'credits': 3,
        'description':
            'Core accounting principles, ledgers, balance sheets, and financial statement analysis.',
      },
      {
        'courseCode': 'BUS202',
        'title': 'Marketing Principles',
        'instructor': 'Mr. Suresh Bandara',
        'credits': 3,
        'description':
            'Consumer behavior, market segmentation, positioning, and brand strategy.',
      },
      {
        'courseCode': 'EC204',
        'title': 'Microeconomics',
        'instructor': 'Dr. Anura Wijesekera',
        'credits': 3,
        'description':
            'Supply and demand, elasticity, market structures, and resource allocation.',
      },
    ],
  };

  static const Map<String, List<Map<String, Object?>>> _attendanceByUser = {
    'stu_001': [
      {
        'userId': 'stu_001',
        'courseCode': 'CS101',
        'courseTitle': 'Introduction to Programming',
        'attendedSessions': 8,
        'totalSessions': 10,
        'percentage': 80.0,
      },
      {
        'userId': 'stu_001',
        'courseCode': 'CS102',
        'courseTitle': 'Data Structures & Algorithms',
        'attendedSessions': 9,
        'totalSessions': 10,
        'percentage': 90.0,
      },
      {
        'userId': 'stu_001',
        'courseCode': 'MA105',
        'courseTitle': 'Discrete Mathematics',
        'attendedSessions': 0,
        'totalSessions': 0,
        'percentage': null,
      },
    ],
    'stu_002': [
      {
        'userId': 'stu_002',
        'courseCode': 'BUS201',
        'courseTitle': 'Financial Accounting',
        'attendedSessions': 6,
        'totalSessions': 8,
        'percentage': 75.0,
      },
      {
        'userId': 'stu_002',
        'courseCode': 'BUS202',
        'courseTitle': 'Marketing Principles',
        'attendedSessions': 10,
        'totalSessions': 10,
        'percentage': 100.0,
      },
      {
        'userId': 'stu_002',
        'courseCode': 'EC204',
        'courseTitle': 'Microeconomics',
        'attendedSessions': 4,
        'totalSessions': 10,
        'percentage': 40.0,
      },
    ],
  };

  List<Map<String, Object>> _timetableForUser(String userId) {
    final todayDate = AppDateUtils.today();
    final today = AppDateUtils.toIsoDate(todayDate);
    final tomorrow = AppDateUtils.toIsoDate(
      todayDate.add(const Duration(days: 1)),
    );

    if (userId == 'stu_001') {
      return [
        {
          'entryId': 'tt_a_001',
          'userId': 'stu_001',
          'courseCode': 'CS101',
          'courseTitle': 'Introduction to Programming',
          'localDisplayDate': today,
          'startTime': '09:00',
          'endTime': '10:30',
          'location': 'Engineering Block - Room 204',
          'instructor': 'Dr. Nimal Fernando',
        },
        {
          'entryId': 'tt_a_002',
          'userId': 'stu_001',
          'courseCode': 'CS102',
          'courseTitle': 'Data Structures & Algorithms',
          'localDisplayDate': today,
          'startTime': '11:00',
          'endTime': '12:30',
          'location': 'Computing Lab 2',
          'instructor': 'Prof. Kavitha Raj',
        },
        {
          'entryId': 'tt_a_003',
          'userId': 'stu_001',
          'courseCode': 'MA105',
          'courseTitle': 'Discrete Mathematics',
          'localDisplayDate': today,
          'startTime': '14:00',
          'endTime': '15:30',
          'location': 'Science Hall B',
          'instructor': 'Dr. Ruwan Jayasinghe',
        },
        {
          'entryId': 'tt_a_004',
          'userId': 'stu_001',
          'courseCode': 'CS102',
          'courseTitle': 'Data Structures & Algorithms',
          'localDisplayDate': tomorrow,
          'startTime': '09:30',
          'endTime': '11:00',
          'location': 'Engineering Block - Room 108',
          'instructor': 'Prof. Kavitha Raj',
        },
        {
          'entryId': 'tt_a_005',
          'userId': 'stu_001',
          'courseCode': 'CS101',
          'courseTitle': 'Introduction to Programming',
          'localDisplayDate': tomorrow,
          'startTime': '13:30',
          'endTime': '15:00',
          'location': 'Computing Lab 1',
          'instructor': 'Dr. Nimal Fernando',
        },
      ];
    }

    if (userId == 'stu_002') {
      return [
        {
          'entryId': 'tt_k_001',
          'userId': 'stu_002',
          'courseCode': 'BUS201',
          'courseTitle': 'Financial Accounting',
          'localDisplayDate': today,
          'startTime': '08:30',
          'endTime': '10:00',
          'location': 'Business Wing - Room 301',
          'instructor': 'Ms. Dilani Perera',
        },
        {
          'entryId': 'tt_k_002',
          'userId': 'stu_002',
          'courseCode': 'BUS202',
          'courseTitle': 'Marketing Principles',
          'localDisplayDate': today,
          'startTime': '10:30',
          'endTime': '12:00',
          'location': 'Management Auditorium',
          'instructor': 'Mr. Suresh Bandara',
        },
        {
          'entryId': 'tt_k_003',
          'userId': 'stu_002',
          'courseCode': 'EC204',
          'courseTitle': 'Microeconomics',
          'localDisplayDate': today,
          'startTime': '15:00',
          'endTime': '16:30',
          'location': 'Business Wing - Room 112',
          'instructor': 'Dr. Anura Wijesekera',
        },
        {
          'entryId': 'tt_k_004',
          'userId': 'stu_002',
          'courseCode': 'EC204',
          'courseTitle': 'Microeconomics',
          'localDisplayDate': tomorrow,
          'startTime': '10:00',
          'endTime': '11:30',
          'location': 'Business Wing - Room 205',
          'instructor': 'Dr. Anura Wijesekera',
        },
        {
          'entryId': 'tt_k_005',
          'userId': 'stu_002',
          'courseCode': 'BUS201',
          'courseTitle': 'Financial Accounting',
          'localDisplayDate': tomorrow,
          'startTime': '14:00',
          'endTime': '15:30',
          'location': 'Seminar Room C',
          'instructor': 'Ms. Dilani Perera',
        },
      ];
    }

    return const [];
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final uri = request.url;
    final path = uri.path;
    final method = request.method.toUpperCase();

    if (method == 'POST' && path == '/login') {
      return _handleLogin(request);
    }

    if (method == 'POST' && path == '/logout') {
      final token = _extractBearerToken(request.headers);
      if (token != null) {
        _revokedTokens.add(token);
      }
      return _jsonResponse(200, {'ok': true});
    }

    final userId = _authenticate(request.headers);
    if (userId == null) {
      return _jsonResponse(401, {
        'message': 'Your session expired. Please sign in again.',
      });
    }

    final requestedUserId = uri.queryParameters['userId'];
    if (requestedUserId != null && requestedUserId != userId) {
      return _jsonResponse(403, {
        'message': 'Access to another student record is denied.',
      });
    }

    if (method == 'GET' && path == '/me/courses') {
      return _jsonResponse(200, {
        'courses': _coursesByUser[userId] ?? const [],
      });
    }

    if (method == 'GET' && path == '/me/timetable') {
      final dateIso = uri.queryParameters['date'] ??
          AppDateUtils.toIsoDate(AppDateUtils.today());
      final entries = _timetableForUser(userId)
          .where((e) => e['localDisplayDate'] == dateIso)
          .toList();
      return _jsonResponse(200, {'entries': entries});
    }

    if (method == 'GET' && path == '/me/attendance') {
      return _jsonResponse(200, {
        'attendance': _attendanceByUser[userId] ?? const [],
      });
    }

    return _jsonResponse(404, {'message': 'Endpoint not found.'});
  }

  Future<http.StreamedResponse> _handleLogin(http.BaseRequest request) async {
    final bodyBytes = await request.finalize().toBytes();
    final bodyText = utf8.decode(bodyBytes);
    final payload = jsonDecode(bodyText) as Map<String, dynamic>;
    final email = (payload['email'] as String? ?? '').trim().toLowerCase();
    final password = payload['password'] as String? ?? '';

    Map<String, String>? matched;
    for (final user in _users) {
      if (user['email']!.toLowerCase() == email &&
          user['password'] == password) {
        matched = user;
        break;
      }
    }

    if (matched == null) {
      return _jsonResponse(401, {
        'message': 'Invalid email or password. Please try again.',
      });
    }

    final token = '$_tokenPrefix${matched['userId']}';
    _revokedTokens.remove(token);

    return _jsonResponse(200, {
      'token': token,
      'user': {
        'userId': matched['userId'],
        'email': matched['email'],
        'fullName': matched['fullName'],
        'studentCode': matched['studentCode'],
      },
    });
  }

  String? _extractBearerToken(Map<String, String> headers) {
    final auth = headers['Authorization'] ?? headers['authorization'];
    if (auth == null || !auth.startsWith('Bearer ')) return null;
    return auth.substring('Bearer '.length).trim();
  }

  String? _authenticate(Map<String, String> headers) {
    final token = _extractBearerToken(headers);
    if (token == null || _revokedTokens.contains(token)) return null;
    if (!token.startsWith(_tokenPrefix)) return null;
    final userId = token.substring(_tokenPrefix.length);
    final exists = _users.any((u) => u['userId'] == userId);
    return exists ? userId : null;
  }

  http.StreamedResponse _jsonResponse(
    int statusCode,
    Map<String, dynamic> body,
  ) {
    final bytes = utf8.encode(jsonEncode(body));
    return http.StreamedResponse(
      Stream<List<int>>.value(bytes),
      statusCode,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

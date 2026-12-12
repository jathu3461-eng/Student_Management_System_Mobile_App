import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../core/errors.dart';
import '../models/attendance_summary.dart';
import '../models/course.dart';
import '../models/timetable_entry.dart';
import '../models/user.dart';

class LoginResponse {
  const LoginResponse({required this.token, required this.user});
  final String token;
  final User user;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = AppConfig.requestTimeout,
  }) : _client = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$normalizedBase$path').replace(queryParameters: query);
  }

  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/login'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );

    if (response.statusCode == 401) {
      final msg = _extractMessage(response.body) ??
          'Invalid email or password. Please try again.';
      throw InvalidCredentialsException(msg);
    }

    _throwIfError(response);

    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return LoginResponse(
      token: map['token'] as String,
      user: User.fromJson(map['user'] as Map<String, dynamic>),
    );
  }

  Future<void> logout(String token) async {
    try {
      await _send(
        () => _client.post(
          _uri('/logout'),
          headers: _authHeaders(token),
        ),
      );
    } catch (_) {
      // Logout must remain safe and non-blocking when offline.
    }
  }

  Future<List<Course>> fetchCourses(String token) async {
    final response = await _send(
      () => _client.get(
        _uri('/me/courses'),
        headers: _authHeaders(token),
      ),
    );
    _throwIfError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final list = map['courses'] as List<dynamic>;
    return list
        .map((e) => Course.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TimetableEntry>> fetchTimetable(
    String token,
    String dateIso,
  ) async {
    final response = await _send(
      () => _client.get(
        _uri('/me/timetable', {'date': dateIso}),
        headers: _authHeaders(token),
      ),
    );
    _throwIfError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final list = map['entries'] as List<dynamic>;
    final entries = list
        .map((e) => TimetableEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    entries.sort((a, b) => a.startTime.compareTo(b.startTime));
    return entries;
  }

  Future<List<AttendanceSummary>> fetchAttendance(String token) async {
    final response = await _send(
      () => _client.get(
        _uri('/me/attendance'),
        headers: _authHeaders(token),
      ),
    );
    _throwIfError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final list = map['attendance'] as List<dynamic>;
    return list
        .map((e) => AttendanceSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Map<String, String> _authHeaders(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const NetworkTimeoutException();
    } on SocketException {
      throw const OfflineException();
    } on http.ClientException {
      throw const OfflineException();
    }
  }

  void _throwIfError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final serverMessage = _extractMessage(response.body);
    switch (response.statusCode) {
      case 401:
        throw UnauthorizedException(
          serverMessage ?? 'Your session expired. Please sign in again.',
        );
      case 403:
        throw ForbiddenException(
          serverMessage ?? 'Access to another student record is denied.',
        );
      case 504:
        throw const NetworkTimeoutException();
      default:
        throw ServerApiException(
          serverMessage ?? 'Server error (${response.statusCode}). Please retry.',
          statusCode: response.statusCode,
        );
    }
  }

  String? _extractMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        return decoded['message'] as String;
      }
    } catch (_) {}
    return null;
  }
}

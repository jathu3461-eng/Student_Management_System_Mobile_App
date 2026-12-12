import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_summary.dart';
import '../models/cache_metadata.dart';
import '../models/course.dart';
import '../models/timetable_entry.dart';

/// Per-user namespaced local cache backed by SharedPreferences.
///
/// Every key is strictly prefixed with `cache:<userId>:` so one student's
/// cached records can never be read by another student, and logout can
/// purge a user's entire cache namespace cleanly.
class LocalCacheStore {
  LocalCacheStore(this._prefs);

  final SharedPreferences _prefs;

  static String _userPrefix(String userId) => 'cache:$userId:';

  static String _coursesKey(String userId) => '${_userPrefix(userId)}courses';

  static String _timetableKey(String userId, String dateIso) =>
      '${_userPrefix(userId)}timetable:$dateIso';

  static String _attendanceKey(String userId) =>
      '${_userPrefix(userId)}attendance';

  Future<void> saveCourses({
    required String userId,
    required List<Course> courses,
    required DateTime fetchedAt,
  }) async {
    final key = _coursesKey(userId);
    final payload = {
      'metadata': CacheMetadata(
        userId: userId,
        resourceKey: 'courses',
        lastSuccessfulFetch: fetchedAt,
      ).toJson(),
      'data': courses.map((c) => c.toJson()).toList(),
    };
    await _prefs.setString(key, jsonEncode(payload));
  }

  CachedResource<List<Course>>? readCourses(String userId) {
    final raw = _prefs.getString(_coursesKey(userId));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final meta =
          CacheMetadata.fromJson(map['metadata'] as Map<String, dynamic>);
      if (meta.userId != userId) return null;
      final list = (map['data'] as List<dynamic>)
          .map((e) => Course.fromJson(e as Map<String, dynamic>))
          .toList();
      return CachedResource(data: list, metadata: meta);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTimetable({
    required String userId,
    required String dateIso,
    required List<TimetableEntry> entries,
    required DateTime fetchedAt,
  }) async {
    final key = _timetableKey(userId, dateIso);
    final payload = {
      'metadata': CacheMetadata(
        userId: userId,
        resourceKey: 'timetable:$dateIso',
        lastSuccessfulFetch: fetchedAt,
      ).toJson(),
      'data': entries.map((e) => e.toJson()).toList(),
    };
    await _prefs.setString(key, jsonEncode(payload));
  }

  CachedResource<List<TimetableEntry>>? readTimetable(
    String userId,
    String dateIso,
  ) {
    final raw = _prefs.getString(_timetableKey(userId, dateIso));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final meta =
          CacheMetadata.fromJson(map['metadata'] as Map<String, dynamic>);
      if (meta.userId != userId) return null;
      final list = (map['data'] as List<dynamic>)
          .map((e) => TimetableEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      return CachedResource(data: list, metadata: meta);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAttendance({
    required String userId,
    required List<AttendanceSummary> items,
    required DateTime fetchedAt,
  }) async {
    final key = _attendanceKey(userId);
    final payload = {
      'metadata': CacheMetadata(
        userId: userId,
        resourceKey: 'attendance',
        lastSuccessfulFetch: fetchedAt,
      ).toJson(),
      'data': items.map((e) => e.toJson()).toList(),
    };
    await _prefs.setString(key, jsonEncode(payload));
  }

  CachedResource<List<AttendanceSummary>>? readAttendance(String userId) {
    final raw = _prefs.getString(_attendanceKey(userId));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final meta =
          CacheMetadata.fromJson(map['metadata'] as Map<String, dynamic>);
      if (meta.userId != userId) return null;
      final list = (map['data'] as List<dynamic>)
          .map((e) => AttendanceSummary.fromJson(e as Map<String, dynamic>))
          .toList();
      return CachedResource(data: list, metadata: meta);
    } catch (_) {
      return null;
    }
  }

  /// Removes every cached key belonging to [userId].
  Future<void> clearUserCache(String userId) async {
    final prefix = _userPrefix(userId);
    final keysToRemove =
        _prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    for (final key in keysToRemove) {
      await _prefs.remove(key);
    }
  }

  /// Utility used by automated tests to verify zero leftover cache entries.
  bool hasAnyCacheForUser(String userId) {
    final prefix = _userPrefix(userId);
    return _prefs.getKeys().any((k) => k.startsWith(prefix));
  }
}

import '../core/errors.dart';
import '../models/attendance_summary.dart';
import '../models/course.dart';
import '../models/timetable_entry.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'local_cache_store.dart';
import 'secure_token_store.dart';

class FetchResult<T> {
  const FetchResult({
    required this.data,
    required this.isFromCache,
    required this.lastUpdated,
    this.refreshWarning,
  });

  final T data;
  final bool isFromCache;
  final DateTime lastUpdated;
  final String? refreshWarning;
}

class RestoredSession {
  const RestoredSession({required this.token, required this.user});
  final String token;
  final User user;
}

/// Repository coordinating remote REST API calls, secure session storage,
/// and per-user offline cache with strict atomic-replacement semantics.
class AcademicRepository {
  AcademicRepository({
    required this.apiClient,
    required this.tokenStore,
    required this.cacheStore,
  });

  final ApiClient apiClient;
  final TokenStore tokenStore;
  final LocalCacheStore cacheStore;

  Future<RestoredSession?> restoreSession() async {
    final token = await tokenStore.readToken();
    final user = await tokenStore.readUser();
    if (token == null || token.isEmpty || user == null) {
      return null;
    }
    return RestoredSession(token: token, user: user);
  }

  Future<RestoredSession> login({
    required String email,
    required String password,
  }) async {
    final result = await apiClient.login(email: email, password: password);
    await tokenStore.saveSession(token: result.token, user: result.user);
    return RestoredSession(token: result.token, user: result.user);
  }

  /// Best-effort server logout followed by guaranteed local token & cache wipe.
  Future<void> logout({String? userId, String? token}) async {
    if (token != null && token.isNotEmpty) {
      await apiClient.logout(token);
    }
    await tokenStore.clearSession();
    if (userId != null && userId.isNotEmpty) {
      await cacheStore.clearUserCache(userId);
    }
  }

  Future<FetchResult<List<Course>>> getCourses({
    required String userId,
    required String token,
  }) async {
    try {
      final live = await apiClient.fetchCourses(token);
      final now = DateTime.now().toUtc();
      await cacheStore.saveCourses(
        userId: userId,
        courses: live,
        fetchedAt: now,
      );
      return FetchResult(
        data: live,
        isFromCache: false,
        lastUpdated: now,
      );
    } on UnauthorizedException {
      rethrow;
    } on AppException catch (err) {
      final cached = cacheStore.readCourses(userId);
      if (cached != null) {
        return FetchResult(
          data: cached.data,
          isFromCache: true,
          lastUpdated: cached.metadata.lastSuccessfulFetch,
          refreshWarning: err.message,
        );
      }
      rethrow;
    }
  }

  Future<FetchResult<List<TimetableEntry>>> getTimetable({
    required String userId,
    required String token,
    required String dateIso,
  }) async {
    try {
      final live = await apiClient.fetchTimetable(token, dateIso);
      final now = DateTime.now().toUtc();
      // Atomic replace: only write cache on valid 200 OK response.
      await cacheStore.saveTimetable(
        userId: userId,
        dateIso: dateIso,
        entries: live,
        fetchedAt: now,
      );
      return FetchResult(
        data: live,
        isFromCache: false,
        lastUpdated: now,
      );
    } on UnauthorizedException {
      rethrow;
    } on AppException catch (err) {
      final cached = cacheStore.readTimetable(userId, dateIso);
      if (cached != null) {
        return FetchResult(
          data: cached.data,
          isFromCache: true,
          lastUpdated: cached.metadata.lastSuccessfulFetch,
          refreshWarning: err.message,
        );
      }
      rethrow;
    }
  }

  Future<FetchResult<List<AttendanceSummary>>> getAttendance({
    required String userId,
    required String token,
  }) async {
    try {
      final live = await apiClient.fetchAttendance(token);
      final now = DateTime.now().toUtc();
      await cacheStore.saveAttendance(
        userId: userId,
        items: live,
        fetchedAt: now,
      );
      return FetchResult(
        data: live,
        isFromCache: false,
        lastUpdated: now,
      );
    } on UnauthorizedException {
      rethrow;
    } on AppException catch (err) {
      final cached = cacheStore.readAttendance(userId);
      if (cached != null) {
        return FetchResult(
          data: cached.data,
          isFromCache: true,
          lastUpdated: cached.metadata.lastSuccessfulFetch,
          refreshWarning: err.message,
        );
      }
      rethrow;
    }
  }
}

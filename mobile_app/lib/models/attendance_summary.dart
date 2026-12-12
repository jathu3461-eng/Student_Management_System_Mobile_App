class AttendanceSummary {
  const AttendanceSummary({
    required this.userId,
    required this.courseCode,
    required this.courseTitle,
    required this.attendedSessions,
    required this.totalSessions,
  });

  final String userId;
  final String courseCode;
  final String courseTitle;
  final int attendedSessions;
  final int totalSessions;

  /// True when no sessions have been held yet (0/0).
  bool get hasNoSessions => totalSessions <= 0;

  /// Safe percentage calculation; returns null when totalSessions == 0.
  double? get percentage {
    if (totalSessions <= 0) return null;
    final clampedAttended = attendedSessions.clamp(0, totalSessions);
    return (clampedAttended / totalSessions) * 100.0;
  }

  /// Human-readable label that never renders NaN or Infinity.
  String get formattedPercentage {
    final pct = percentage;
    if (pct == null) return 'No sessions yet';
    return '${pct.round()}%';
  }

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      userId: json['userId'] as String,
      courseCode: json['courseCode'] as String,
      courseTitle: json['courseTitle'] as String,
      attendedSessions: (json['attendedSessions'] as num).toInt(),
      totalSessions: (json['totalSessions'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'courseCode': courseCode,
        'courseTitle': courseTitle,
        'attendedSessions': attendedSessions,
        'totalSessions': totalSessions,
        'percentage': percentage,
      };
}

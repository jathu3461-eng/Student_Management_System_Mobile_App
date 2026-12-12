class TimetableEntry {
  const TimetableEntry({
    required this.entryId,
    required this.userId,
    required this.courseCode,
    required this.courseTitle,
    required this.localDisplayDate,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.instructor,
  });

  final String entryId;
  final String userId;
  final String courseCode;
  final String courseTitle;
  final String localDisplayDate;
  final String startTime;
  final String endTime;
  final String location;
  final String instructor;

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      entryId: json['entryId'] as String,
      userId: json['userId'] as String,
      courseCode: json['courseCode'] as String,
      courseTitle: json['courseTitle'] as String,
      localDisplayDate: json['localDisplayDate'] as String,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      location: json['location'] as String,
      instructor: json['instructor'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'entryId': entryId,
        'userId': userId,
        'courseCode': courseCode,
        'courseTitle': courseTitle,
        'localDisplayDate': localDisplayDate,
        'startTime': startTime,
        'endTime': endTime,
        'location': location,
        'instructor': instructor,
      };
}

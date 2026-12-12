class Course {
  const Course({
    required this.courseCode,
    required this.title,
    required this.instructor,
    this.credits = 3,
    this.description = '',
  });

  final String courseCode;
  final String title;
  final String instructor;
  final int credits;
  final String description;

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      courseCode: json['courseCode'] as String,
      title: json['title'] as String,
      instructor: json['instructor'] as String,
      credits: (json['credits'] as num?)?.toInt() ?? 3,
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'courseCode': courseCode,
        'title': title,
        'instructor': instructor,
        'credits': credits,
        'description': description,
      };
}

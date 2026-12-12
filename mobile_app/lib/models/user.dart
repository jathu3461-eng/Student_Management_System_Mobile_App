class User {
  const User({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.studentCode,
  });

  final String userId;
  final String email;
  final String fullName;
  final String studentCode;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: json['userId'] as String,
      email: json['email'] as String,
      fullName: json['fullName'] as String,
      studentCode: json['studentCode'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'fullName': fullName,
        'studentCode': studentCode,
      };
}

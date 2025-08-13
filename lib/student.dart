class Student {
  final String id;
  final String name;
  final String studentNo;
  final String className;
  final String parentName;
  final String parentPhone;
  final String email;
  final double attendancePercent; // 0.0–1.0 (eski verin için)
  final String? photoUrl;

  const Student({
    required this.id,
    required this.name,
    required this.studentNo,
    required this.className,
    required this.parentName,
    required this.parentPhone,
    required this.email,
    required this.attendancePercent,
    this.photoUrl,
  });
}

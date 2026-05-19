class Session {
  final Map<String, dynamic>? skill;
  final DateTime scheduledAt;
  final DateTime? createdAt;
  final String status;
  final String studentId;
  final String tutorId;
  final String? studentName;
  final String? tutorName;
  final String? studentImage;
  final String? tutorImage;
  final String verifCode;
  final String? id;
  final int? price;

  Session({
    this.skill,
    required this.scheduledAt,
    this.createdAt,
    required this.status,
    required this.studentId,
    required this.tutorId,
    this.studentName,
    this.tutorName,
    this.studentImage,
    this.tutorImage,
    required this.verifCode,
    this.id,
    this.price,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is String && v.isNotEmpty) {
        try { return DateTime.parse(v); } catch (_) { return null; }
      }
      return null;
    }

    final student = json['student'];
    final tutor = json['tutor'];

    return Session(
      skill: json['skill'] != null ? Map<String, dynamic>.from(json['skill']) : null,
      scheduledAt: DateTime.parse(json['scheduledAt']),
      createdAt: parseDate(json['createdAt']),
      status: json['status'],
      // Lee del backend (student.id) o del cache (studentId).
      studentId: student is Map
          ? (student['id'] ?? '')
          : (json['studentId'] ?? ''),
      tutorId: tutor is Map
          ? (tutor['id'] ?? '')
          : (json['tutorId'] ?? ''),
      // Name + image embebidos por el backend. En el cache también persisten.
      studentName: student is Map ? student['name'] : json['studentName'],
      tutorName: tutor is Map ? tutor['name'] : json['tutorName'],
      studentImage: student is Map ? student['profileImageUrl'] : json['studentImage'],
      tutorImage: tutor is Map ? tutor['profileImageUrl'] : json['tutorImage'],
      verifCode: json['verifCode'] ?? '',
      id: json['id'],
      price: json['price'] is int ? json['price'] : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (skill != null) 'skill': skill,
      'scheduledAt': scheduledAt.toIso8601String(),
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      'status': status,
      'student': {
        'id': studentId,
        'name': studentName ?? '',
        if (studentImage != null) 'profileImageUrl': studentImage,
      },
      'tutor': {
        'id': tutorId,
        'name': tutorName ?? '',
        if (tutorImage != null) 'profileImageUrl': tutorImage,
      },
      'verifCode': verifCode,
      if (price != null) 'price': price,
    };
  }
}

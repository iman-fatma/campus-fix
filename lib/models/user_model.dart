class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String studentId;
  final String deptId;
  final String role;
  final String department;
  final int semester; // 0 = semester set nahi hai
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.studentId,
    this.deptId = '',
    required this.role,
    this.department = 'Computer Science',
    this.semester = 0,
    this.createdAt,
  });

  // Convert UserModel to Map for Firestore JSON saving
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'studentId': studentId,
      'deptId': deptId,
      'role': role,
      'department': department,
      'semester': semester,
      'createdAt': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }

  // Create UserModel from Firestore Document Map
  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    String name = (map['fullName'] ??
        map['name'] ??
        map['full_name'] ??
        map['studentName'] ??
        map['student_name'] ??
        '')
        .toString()
        .trim();

    if (name.isEmpty && map['email'] != null) {
      String emailStr = map['email'].toString().trim();
      if (emailStr.contains('@')) {
        String prefix = emailStr.split('@')[0];
        name = prefix
            .replaceAll('.', ' ')
            .replaceAll('_', ' ')
            .split(' ')
            .where((s) => s.isNotEmpty)
            .map((str) => '${str[0].toUpperCase()}${str.substring(1)}')
            .join(' ');
      } else {
        name = emailStr;
      }
    }
    if (name.isEmpty) name = 'Student';

    String dId = (map['deptId'] ??
        map['dept_id'] ??
        map['departmentId'] ??
        map['department_id'] ??
        '')
        .toString()
        .trim();

    String sId = (map['studentId'] ??
        map['student_id'] ??
        map['id'] ??
        map['rollNo'] ??
        map['roll_no'] ??
        '')
        .toString()
        .trim();

    if (dId.isEmpty && sId.isNotEmpty) {
      dId = sId;
    } else if (sId.isEmpty && dId.isNotEmpty) {
      sId = dId;
    }

    return UserModel(
      uid: id,
      email: map['email'] ?? map['mail'] ?? '',
      fullName: name,
      studentId: sId,
      deptId: dId,
      role: map['role'] ?? 'Student',
      department: map['department'] ?? map['dept'] ?? map['deptName'] ?? map['department_name'] ?? 'Computer Science',
      // number ho ya string, dono handle ho jayenge
      semester: int.tryParse('${map['semester']}') ?? 0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString())
          : null,
    );
  }

  // Sample default fallback user
  factory UserModel.defaultMock() {
    return UserModel(
      uid: 'student_user',
      email: 'student@northbridge.edu',
      fullName: 'Student',
      studentId: 'ST-001',
      deptId: 'CS-001',
      role: 'Student',
      department: 'Computer Science',
      createdAt: DateTime.now(),
    );
  }

  String get displayDeptId {
    if (deptId.isNotEmpty) return deptId;
    if (studentId.isNotEmpty) return studentId;
    return 'N/A';
  }

  String get initials {
    if (fullName.trim().isEmpty) return 'ST';
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return fullName.substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}
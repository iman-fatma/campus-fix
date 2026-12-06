enum DraftStatus { pending, uploading, failed }

/// A complaint saved on the phone until it has reached Firestore.
class ComplaintDraft {
  ComplaintDraft({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.locationDetail,
    required this.priority,
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    required this.studentId,
    required this.studentEmail,
    this.studentDisplayName = '',
    this.accuracy,
    this.address = '',
    this.imageFileName,
    this.imageUrl,
    this.status = DraftStatus.pending,
    this.attempts = 0,
    this.lastError,
  });

  /// Also the Firestore document id (generated on the phone).
  final String id;
  final String category; // tile label, e.g. 'AC & Fans'
  final String title;
  final String description;
  final String locationDetail; // building / room typed by the student
  final String priority;
  final double latitude;
  final double longitude;
  final double? accuracy; // GPS accuracy in meters
  final DateTime capturedAt; // when the problem was photographed
  final String studentId;
  final String studentEmail;
  final String studentDisplayName;

  // These change while syncing.
  String address; // '' = not resolved yet
  String? imageFileName; // file inside the app's drafts folder
  String? imageUrl; // set once Cloudinary upload succeeded
  DraftStatus status;
  int attempts; // only real failures count, not "no internet"
  String? lastError;

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'title': title,
    'description': description,
    'locationDetail': locationDetail,
    'priority': priority,
    'latitude': latitude,
    'longitude': longitude,
    'accuracy': accuracy,
    'capturedAt': capturedAt.millisecondsSinceEpoch,
    'studentId': studentId,
    'studentEmail': studentEmail,
    'studentDisplayName': studentDisplayName,
    'address': address,
    'imageFileName': imageFileName,
    'imageUrl': imageUrl,
    'status': status.name,
    'attempts': attempts,
    'lastError': lastError,
  };

  factory ComplaintDraft.fromJson(Map<String, dynamic> j) => ComplaintDraft(
    id: j['id'] as String,
    category: j['category'] as String,
    title: j['title'] as String,
    description: j['description'] as String,
    locationDetail: j['locationDetail'] as String,
    priority: j['priority'] as String,
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    accuracy: (j['accuracy'] as num?)?.toDouble(),
    capturedAt: DateTime.fromMillisecondsSinceEpoch(j['capturedAt'] as int),
    studentId: j['studentId'] as String,
    studentEmail: j['studentEmail'] as String,
    studentDisplayName: (j['studentDisplayName'] as String?) ?? '',
    address: (j['address'] as String?) ?? '',
    imageFileName: j['imageFileName'] as String?,
    imageUrl: j['imageUrl'] as String?,
    status: DraftStatus.values.firstWhere(
          (s) => s.name == j['status'],
      orElse: () => DraftStatus.pending,
    ),
    attempts: (j['attempts'] as num?)?.toInt() ?? 0,
    lastError: j['lastError'] as String?,
  );
}
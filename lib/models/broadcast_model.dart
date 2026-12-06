import 'package:cloud_firestore/cloud_firestore.dart';

class BroadcastModel {
  final String id;
  final String title;
  final String body;

  /// 'all' (or empty) = every student, otherwise a department name.
  final String target;
  final DateTime createdAt;

  const BroadcastModel({
    required this.id,
    required this.title,
    required this.body,
    required this.target,
    required this.createdAt,
  });

  bool get isForAll {
    final t = target.trim().toLowerCase();
    return t.isEmpty || t == 'all';
  }

  factory BroadcastModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    // createdAt can be null for a moment while the server timestamp resolves.
    final ts = data['createdAt'];
    return BroadcastModel(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      target: data['target'] ?? 'all',
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}
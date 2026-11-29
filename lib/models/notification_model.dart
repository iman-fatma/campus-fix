import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String complaintId;
  final String title;
  final String body;
  final String ticketNumber;
  final DateTime createdAt;
  final bool read;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.complaintId,
    required this.title,
    required this.body,
    required this.ticketNumber,
    required this.createdAt,
    required this.read,
  });

  factory NotificationModel.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    // createdAt is briefly null on the device that just wrote the document
    // (server timestamp not resolved yet), so we fall back to "now".
    final ts = data['createdAt'];
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      complaintId: data['complaintId'] ?? '',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      ticketNumber: data['ticketNumber'] ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      read: data['read'] ?? false,
    );
  }
}
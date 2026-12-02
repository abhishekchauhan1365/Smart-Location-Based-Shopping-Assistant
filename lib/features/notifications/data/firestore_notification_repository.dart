import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Cloud Firestore implementation of [NotificationRepository] backed by `notification_history`.
class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection('notification_history');

  @override
  Stream<List<NotificationLogEntry>> watchNotificationHistory(
    String userId, {
    int limit = 30,
  }) {
    return _history
        .where('userId', isEqualTo: userId)
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => NotificationLogEntry.fromMap(
                  doc.data(),
                  docId: doc.id,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<DateTime?> getLatestDeliveredAtForStore(
    String userId,
    String storeId,
  ) async {
    final snap = await _history
        .where('userId', isEqualTo: userId)
        .where('storeId', isEqualTo: storeId)
        .orderBy('sentAt', descending: true)
        .limit(10)
        .get();

    for (final doc in snap.docs) {
      final entry = NotificationLogEntry.fromMap(doc.data(), docId: doc.id);
      if (!entry.wasSuppressed) {
        return entry.sentAt;
      }
    }
    return null;
  }

  @override
  Future<void> recordNotification(NotificationLogEntry entry) async {
    // Rules disallow updates on notification_history; always create a fresh document.
    final docRef = entry.id.isEmpty ? _history.doc() : _history.doc(entry.id);
    final persisted = NotificationLogEntry(
      id: docRef.id,
      userId: entry.userId,
      storeId: entry.storeId,
      storeName: entry.storeName,
      matchedItemNames: entry.matchedItemNames,
      itemCount: entry.itemCount,
      wasSuppressed: entry.wasSuppressed,
      suppressionReason: entry.suppressionReason,
      transitionType: entry.transitionType,
      distanceMeters: entry.distanceMeters,
      speedMps: entry.speedMps,
      accuracyMeters: entry.accuracyMeters,
      sentAt: entry.sentAt,
    );
    await docRef.set(persisted.toFirestoreMap());
  }

  @override
  Future<void> clearHistory(String userId) async {
    final snap = await _history.where('userId', isEqualTo: userId).get();
    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}

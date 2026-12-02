import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Cloud Firestore implementation of [HistoryRepository] backed by `shopping_history`.
class FirestoreHistoryRepository implements HistoryRepository {
  FirestoreHistoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection('shopping_history');

  @override
  Stream<List<ShoppingHistoryEntry>> watchHistory(String userId) {
    return _history
        .where('userId', isEqualTo: userId)
        .orderBy('purchasedAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => ShoppingHistoryEntry.fromMap(
                  doc.data(),
                  docId: doc.id,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> recordPurchase(ShoppingHistoryEntry entry) async {
    final docRef = entry.id.isEmpty ? _history.doc() : _history.doc(entry.id);
    final persisted = ShoppingHistoryEntry(
      id: docRef.id,
      userId: entry.userId,
      itemId: entry.itemId,
      itemName: entry.itemName,
      category: entry.category,
      quantity: entry.quantity,
      unit: entry.unit,
      storeId: entry.storeId,
      storeName: entry.storeName,
      purchasedAt: entry.purchasedAt,
    );
    await docRef.set(persisted.toFirestoreMap());
  }

  @override
  Future<void> deleteHistoryEntry(String userId, String historyId) async {
    await _history.doc(historyId).delete();
  }

  @override
  Future<void> clearHistory(String userId) async {
    final snap = await _history.where('userId', isEqualTo: userId).get();
    if (snap.docs.isEmpty) return;

    const maxBatchSize = 400;
    for (var i = 0; i < snap.docs.length; i += maxBatchSize) {
      final batch = _firestore.batch();
      final end = (i + maxBatchSize < snap.docs.length)
          ? i + maxBatchSize
          : snap.docs.length;
      for (var j = i; j < end; j++) {
        batch.delete(snap.docs[j].reference);
      }
      await batch.commit();
    }
  }
}

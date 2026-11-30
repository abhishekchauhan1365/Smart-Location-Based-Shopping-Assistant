import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Cloud Firestore implementation of [ShoppingRepository] scoped per user UID.
class FirestoreShoppingRepository implements ShoppingRepository {
  FirestoreShoppingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('shopping_items');

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection('shopping_history');

  @override
  Stream<List<ShoppingItem>> watchItems(String userId) {
    return _items.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => ShoppingItem.fromMap(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) {
        if (a.isPurchased != b.isPurchased) {
          return a.isPurchased ? 1 : -1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      return list;
    });
  }

  @override
  Future<void> upsertItem(ShoppingItem item) async {
    final docRef = item.id.isEmpty ? _items.doc() : _items.doc(item.id);
    final persisted = item.copyWith(id: docRef.id);
    await docRef.set(persisted.toFirestoreMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteItem(String userId, String itemId) async {
    await _items.doc(itemId).delete();
  }

  @override
  Future<void> togglePurchased(
    ShoppingItem item, {
    required bool isPurchased,
    String? storeName,
  }) async {
    final now = DateTime.now();
    final batch = _firestore.batch();

    batch.update(_items.doc(item.id), <String, dynamic>{
      'isPurchased': isPurchased,
      'purchasedAt': isPurchased ? Timestamp.fromDate(now) : null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (isPurchased) {
      final historyDoc = _history.doc();
      final entry = ShoppingHistoryEntry(
        id: historyDoc.id,
        userId: item.userId,
        itemId: item.id,
        itemName: item.name,
        category: item.category,
        quantity: item.quantity,
        unit: item.unit,
        storeId: item.storeId,
        storeName: storeName,
        purchasedAt: now,
      );
      batch.set(historyDoc, entry.toFirestoreMap());
    }

    await batch.commit();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Cloud Firestore implementation of [StoreRepository] scoped per user UID.
class FirestoreStoreRepository implements StoreRepository {
  FirestoreStoreRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _stores =>
      _firestore.collection('stores');

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('shopping_items');

  @override
  Stream<List<SavedStore>> watchStores(String userId) {
    return _stores.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => SavedStore.fromMap(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) {
        if (a.isActive != b.isActive) {
          return a.isActive ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return list;
    });
  }

  @override
  Future<void> upsertStore(SavedStore store) async {
    final docRef = store.id.isEmpty ? _stores.doc() : _stores.doc(store.id);
    final persisted = store.copyWith(id: docRef.id);
    await docRef.set(persisted.toFirestoreMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteStore(String userId, String storeId) async {
    // Clear dangling storeId links on user's shopping items when a store is deleted.
    final linkedItems = await _items
        .where('userId', isEqualTo: userId)
        .where('storeId', isEqualTo: storeId)
        .get();

    final batch = _firestore.batch();
    for (final doc in linkedItems.docs) {
      batch.update(doc.reference, <String, dynamic>{
        'storeId': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.delete(_stores.doc(storeId));
    await batch.commit();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

/// Accès Firestore aux collections du contrat campus. Aucune donnée locale ou démo ne masque les erreurs.
class FirebaseCampusRepository {
  FirebaseCampusRepository(this.db, this.auth);
  final FirebaseFirestore db;
  final FirebaseAuth auth;

  CollectionReference<Map<String, dynamic>> collection(String name) => db.collection(name);

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> watchQuery(
    String collection, {
    String? field,
    Object? equals,
    String? orderBy,
    bool descending = false,
    int limit = 100,
  }) {
    Query<Map<String, dynamic>> query = db.collection(collection);
    if (field != null) query = query.where(field, isEqualTo: equals);
    if (orderBy != null) query = query.orderBy(orderBy, descending: descending);
    return query.limit(limit.clamp(1, 100)).snapshots().map((snapshot) => snapshot.docs);
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getQuery(
    String collection, {
    String? field,
    Object? equals,
    String? orderBy,
    bool descending = false,
    int limit = 100,
  }) async {
    Query<Map<String, dynamic>> query = db.collection(collection);
    if (field != null) query = query.where(field, isEqualTo: equals);
    if (orderBy != null) query = query.orderBy(orderBy, descending: descending);
    final snapshot = await query.limit(limit.clamp(1, 100)).get(const GetOptions(source: Source.server));
    return snapshot.docs;
  }

  Future<Map<String, dynamic>?> profile(String uid) async {
    final doc = await db.collection('users').doc(uid).get(const GetOptions(source: Source.server));
    return doc.exists ? doc.data() : null;
  }

  Stream<Map<String, dynamic>?> watchProfile(String uid) =>
      db.collection('users').doc(uid).snapshots().map((doc) => doc.data());
}

final firebaseCampusRepositoryProvider = Provider<FirebaseCampusRepository>(
    (ref) => FirebaseCampusRepository(ref.watch(firestoreProvider), ref.watch(firebaseAuthProvider)));

final myCampusNotificationsProvider = StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final user = ref.watch(firebaseAuthProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref
      .watch(firebaseCampusRepositoryProvider)
      .watchQuery('notifications', field: 'recipientUid', equals: user.uid, orderBy: 'createdAt', descending: true);
});

final tuitionPaymentsProvider = StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final user = ref.watch(firebaseAuthProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref
      .watch(firebaseCampusRepositoryProvider)
      .watchQuery('tuition_payments', field: 'studentUid', equals: user.uid, orderBy: 'createdAt', descending: true);
});

final scholarshipsProvider = StreamProvider<List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final user = ref.watch(firebaseAuthProvider).currentUser;
  if (user == null) return Stream.value(const []);
  final repository = ref.watch(firebaseCampusRepositoryProvider);
  return Stream.fromFuture(repository.profile(user.uid)).asyncExpand((profile) {
    final universityId = profile?['universityId']?.toString() ?? '';
    if (universityId.isEmpty) return Stream.value(const <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    return repository
        .collection('scholarships')
        .where('universityId', isEqualTo: universityId)
        .where('isPublished', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  });
});

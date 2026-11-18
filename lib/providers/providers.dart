import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_campus_repository.dart';
import '../models/academic_scope.dart';
import '../models/appwrite_models.dart';
import '../models/models.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus { unknown, signedOut, signedIn }

final authStatusProvider = StateProvider<AuthStatus>((ref) => AuthStatus.unknown);
final studentsProvider = StateProvider<List<Student>>((ref) => []);
final teachersProvider = StateProvider<List<Teacher>>((ref) => []);
final uesProvider = StateProvider<List<UE>>((ref) => []);
final enrollmentsProvider = StateProvider<List<Enrollment>>((ref) => []);
final currentUserProvider = StateProvider<UniFlowUser?>((ref) => null);
final currentRoleProvider = Provider<UniFlowRole>((ref) => mapRole(ref.watch(currentUserProvider)?.role));
final academicScopeProvider = Provider<AcademicScope>((ref) => AcademicScope.forUser(ref.watch(currentUserProvider)));
final scopeSelectionProvider = StateProvider<ScopeSelection?>((ref) => null);

class ScopeSelection {
  final String program;
  final String level;
  const ScopeSelection({required this.program, this.level = ''});
}

final effectiveScopeProvider = Provider<AcademicScope>((ref) {
  final scope = ref.watch(academicScopeProvider);
  final selection = ref.watch(scopeSelectionProvider);
  return scope.selectable && selection != null
      ? scope.narrowedTo(program: selection.program, level: selection.level)
      : scope;
});

String _str(Map<String, dynamic> d, String key, [String fallback = '']) => (d[key] ?? fallback).toString();
int? _int(Object? value) => value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
AcademicCourse _course(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data();
  return AcademicCourse(
      id: doc.id,
      code: _str(d, 'code'),
      name: _str(d, 'name'),
      description: d['description']?.toString(),
      university: _str(d, 'universityId'),
      program: _str(d, 'programId'),
      level: _str(d, 'level'),
      teacherId: d['teacherUid']?.toString(),
      teacherName: d['teacherName']?.toString(),
      credits: _int(d['credits']),
      hours: _int(d['hours']),
      classroom: d['classroom']?.toString(),
      type: d['type']?.toString());
}

AcademicSchedule _schedule(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data();
  return AcademicSchedule(
      id: doc.id,
      courseId: _str(d, 'courseId'),
      courseCode: _str(d, 'courseCode'),
      dayOfWeek: _str(d, 'dayOfWeek'),
      startTime: _str(d, 'startTime'),
      endTime: _str(d, 'endTime'),
      classroom: _str(d, 'classroom'),
      type: d['type']?.toString(),
      university: _str(d, 'universityId'),
      program: _str(d, 'programId'),
      level: _str(d, 'level'),
      courseName: _str(d, 'courseName'),
      teacherName: _str(d, 'teacherName'),
      group: _str(d, 'group'),
      semester: _str(d, 'semester'),
      academicYear: _str(d, 'academicYear'));
}

Query<Map<String, dynamic>>? _scopedQuery(
    FirebaseFirestore db, String collection, AcademicScope scope, String universityId) {
  if (scope.nothing || universityId.isEmpty) return null;
  Query<Map<String, dynamic>> q =
      db.collection(collection).where('universityId', isEqualTo: universityId).where('isPublished', isEqualTo: true);
  if (scope.filterByProgram) q = q.where('programId', isEqualTo: scope.program.trim());
  if (scope.filterByLevel) q = q.where('level', isEqualTo: scope.level.trim());
  return q.limit(100);
}

final scopedCoursesProvider = StreamProvider<List<AcademicCourse>>((ref) {
  if (ref.watch(authStatusProvider) != AuthStatus.signedIn) return Stream.value(const []);
  final user = ref.watch(currentUserProvider);
  if (user == null || user.status != 'active') return Stream.value(const []);
  final query = _scopedQuery(
      ref.watch(firestoreProvider), 'academic_courses', ref.watch(effectiveScopeProvider), user.universityId);
  return query == null ? Stream.value(const []) : query.snapshots().map((s) => s.docs.map(_course).toList());
});
final scopedSchedulesProvider = StreamProvider<List<AcademicSchedule>>((ref) {
  if (ref.watch(authStatusProvider) != AuthStatus.signedIn) return Stream.value(const []);
  final user = ref.watch(currentUserProvider);
  if (user == null || user.status != 'active') return Stream.value(const []);
  final scope = ref.watch(effectiveScopeProvider);
  final query = _scopedQuery(ref.watch(firestoreProvider), 'academic_schedules', scope, user.universityId);
  return query == null ? Stream.value(const []) : query.snapshots().map((s) => s.docs.map(_schedule).toList());
});
final scopedEnrollmentsProvider = StreamProvider<List<Enrollment>>((ref) {
  if (ref.watch(authStatusProvider) != AuthStatus.signedIn) return Stream.value(const []);
  final user = ref.watch(currentUserProvider);
  if (user == null || user.status != 'active') return Stream.value(const []);
  return ref
      .watch(firestoreProvider)
      .collection('academic_enrollments')
      .where('studentUid', isEqualTo: user.uid)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((doc) {
            final raw = doc.data();
            final created = raw['createdAt'];
            final date = created is Timestamp
                ? created.toDate()
                : DateTime.tryParse('$created') ?? DateTime.fromMillisecondsSinceEpoch(0);
            return Enrollment(
                id: doc.id,
                studentId: _str(raw, 'studentUid'),
                ueId: _str(raw, 'courseId'),
                status: _str(raw, 'status', 'pending'),
                date: date);
          }).toList());
});

final sessionBootstrapProvider = FutureProvider<void>((ref) async {
  final auth = ref.read(authRepositoryProvider);
  try {
    final user = await auth.getCurrentUserStrict();
    ref.read(currentUserProvider.notifier).state = user;
    ref.read(authStatusProvider.notifier).state = user == null ? AuthStatus.signedOut : AuthStatus.signedIn;
  } catch (_) {
    ref.read(currentUserProvider.notifier).state = null;
    ref.read(authStatusProvider.notifier).state = AuthStatus.signedOut;
  }
});

/// Rafraîchit les projections historiques depuis les seules collections canoniques; aucun annuaire/seed n'est synthétisé.
final academicSyncProvider = FutureProvider<void>((ref) async {
  if (ref.watch(authStatusProvider) != AuthStatus.signedIn) return;
  final user = ref.watch(currentUserProvider);
  if (user == null || user.status != 'active') return;
  final courses = await ref.watch(scopedCoursesProvider.future);
  final enrollments = await ref.watch(scopedEnrollmentsProvider.future);
  ref.read(studentsProvider.notifier).state = const [];
  ref.read(teachersProvider.notifier).state = const [];
  ref.read(uesProvider.notifier).state = courses.map(UE.fromCourse).toList();
  ref.read(enrollmentsProvider.notifier).state = enrollments;
});
final studentSearchProvider = StateProvider<String>((ref) => '');
final teacherSearchProvider = StateProvider<String>((ref) => '');
final ueSearchProvider = StateProvider<String>((ref) => '');
final filteredStudentsProvider = Provider<List<Student>>((ref) => const []);
final filteredTeachersProvider = Provider<List<Teacher>>((ref) => const []);
final filteredUEsProvider = Provider<List<UE>>((ref) {
  final q = ref.watch(ueSearchProvider).toLowerCase();
  final list = ref.watch(uesProvider);
  return q.isEmpty
      ? list
      : list.where((e) => e.title.toLowerCase().contains(q) || e.code.toLowerCase().contains(q)).toList();
});
Student? findStudent(WidgetRef ref, String id) =>
    ref.read(studentsProvider).where((s) => s.id == id).cast<Student?>().firstOrNull;
Teacher? findTeacher(WidgetRef ref, String id) =>
    ref.read(teachersProvider).where((s) => s.id == id).cast<Teacher?>().firstOrNull;
UE? findUE(WidgetRef ref, String id) => ref.read(uesProvider).where((s) => s.id == id).cast<UE?>().firstOrNull;

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_validation_helper.dart';

class AdminValidationsScreen extends ConsumerStatefulWidget {
  const AdminValidationsScreen({super.key});
  @override ConsumerState<AdminValidationsScreen> createState() => _AdminValidationsScreenState();
}

class _AdminValidationsScreenState extends ConsumerState<AdminValidationsScreen> {
  static const _cats = ['Tout','Inscriptions','Comptes','Paiements','Rendus','Notes','Cours & EDT','Présences','Salles','Bourses'];
  static const _collections = ['academic_enrollments','users','tuition_payments','academic_submissions','academic_grades','academic_courses','academic_schedules','academic_assignments','attendance_records','attendance_sessions','classrooms','scholarships','academic_library'];
  int _cat = 0;
  bool _pendingOnly = false, _busy = false;
  String _search = '';
  List<String> _selected() { if (_cat == 0) return _collections; return switch (_cat) { 1 => ['academic_enrollments'], 2 => ['users'], 3 => ['tuition_payments'], 4 => ['academic_submissions'], 5 => ['academic_grades'], 6 => ['academic_courses','academic_schedules','academic_assignments'], 7 => ['attendance_records','attendance_sessions'], 8 => ['classrooms'], _ => ['scholarships','academic_library'] }; }

  @override Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (user == null || user.role.trim().toLowerCase() != 'admin' || user.status.trim().toLowerCase() != 'active') return Scaffold(backgroundColor: dark ? AppColors.darkBackground : AppColors.background, body: Center(child: Text('Accès réservé à un compte administrateur actif.', style: TextStyle(color: dark ? AppColors.darkTextPrimary : AppColors.textPrimary))));
    final db = ref.watch(firestoreProvider);
    final cols = _selected();
    return Scaffold(backgroundColor: dark ? AppColors.darkBackground : AppColors.background, appBar: AppBar(title: const Text('Validations'), backgroundColor: dark ? AppColors.darkSurface : AppColors.cardWhite), body: Column(children: [
      SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [for (var i = 0; i < _cats.length; i++) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(_cats[i]), selected: _cat == i, onSelected: (_) => setState(() => _cat = i)))])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8), child: Row(children: [FilterChip(label: const Text('En attente uniquement'), selected: _pendingOnly, onSelected: (v) => setState(() => _pendingOnly = v)), const Spacer(), if (cols.any((c) => c == 'academic_enrollments' || c == 'academic_submissions')) TextButton.icon(onPressed: _busy ? null : () => _approveAll(db, user.uid, user.universityId, cols), icon: const Icon(Icons.done_all), label: const Text('Tout approuver'))])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: TextField(onChanged: (v) => setState(() => _search = v.trim().toLowerCase()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Rechercher', border: OutlineInputBorder()))),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, uniClearance), children: [for (final col in cols) _section(db, user.uid, user.universityId, col, dark)])),
    ]));
  }

  Widget _section(FirebaseFirestore db, String uid, String university, String collection, bool dark) {
    Query<Map<String, dynamic>> query = db.collection(collection).where('universityId', isEqualTo: university);
    if (collection == 'scholarships' || collection == 'academic_library') query = query.where('isPublished', isEqualTo: true);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: query.limit(500).snapshots(), builder: (context, s) {
      if (s.hasError) return Padding(padding: const EdgeInsets.all(12), child: Text('Lecture impossible : ${s.error}'));
      if (!s.hasData) return const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator()));
      final docs = s.data!.docs.where((d) { final x = d.data(); if (_pendingOnly && !isPendingValidationDoc(collection, x)) return false; return _search.isEmpty || x.toString().toLowerCase().contains(_search); }).toList();
      if (docs.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('${_label(collection)} · ${docs.length}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: dark ? AppColors.darkTextPrimary : AppColors.textPrimary))), for (final d in docs) _card(db, collection, d.id, d.data(), uid, university, dark)]);
    });
  }

  Widget _card(FirebaseFirestore db, String col, String id, Map<String, dynamic> data, String uid, String university, bool dark) {
    final actions = validationActionsFor(col, data, id, 'admin', uid);
    final title = (data['displayName'] ?? data['title'] ?? data['name'] ?? data['courseName'] ?? id).toString();
    return Card(color: dark ? AppColors.darkSurface : AppColors.cardWhite, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: dark ? AppColors.darkBorder : AppColors.inputBorder)), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: dark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
      const SizedBox(height: 5),
      Text('${data['status'] ?? data['role'] ?? '—'} · ${data['email'] ?? data['studentUid'] ?? ''}', style: TextStyle(color: dark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
      Wrap(spacing: 6, runSpacing: 6, children: [for (final a in actions) ActionChip(label: Text(a.label), onPressed: _busy ? null : () => _apply(db, col, id, data, a, uid, university)), if (col == 'users' && (data['uid'] ?? id) != uid) ActionChip(label: const Text('Rôle'), onPressed: () => _roleSheet(db, id, data, uid, university)), if (col == 'users' && (data['uid'] ?? id) != uid) ActionChip(label: const Text('Éditer cursus'), onPressed: () => _cursusSheet(db, id, data, uid, university))]),
    ])));
  }

  Future<void> _apply(FirebaseFirestore db, String col, String id, Map<String, dynamic> data, CampusValidationAction a, String uid, String university) async {
    setState(() => _busy = true);
    try { await applyCampusValidation(db: db, collection: col, docId: id, patch: a.patch, actorUniversityId: university, actorUid: uid, recipientUid: (data['studentUid'] ?? data['uid'])?.toString(), notifyTitle: a.notifyTitle, notifyMessage: a.notifyMessage); if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${a.label} effectué'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _approveAll(FirebaseFirestore db, String uid, String university, List<String> cols) async {
    setState(() => _busy = true);
    try {
      for (final col in cols.where((c) => c == 'academic_enrollments' || c == 'academic_submissions')) {
        final snap = await db.collection(col).where('universityId', isEqualTo: university).limit(500).get();
        for (final d in snap.docs) {
          final status = (d.data()['status'] ?? '').toString().trim().toLowerCase();
          if (status != 'pending' && status != 'submitted') continue;
          final matches = validationActionsFor(col, d.data(), d.id, 'admin', uid).where((a) => a.id == 'approved' || a.id == 'validated').toList();
          if (matches.isEmpty) continue;
          final action = matches.first;
          await applyCampusValidation(db: db, collection: col, docId: d.id, patch: action.patch, actorUniversityId: university, actorUid: uid, recipientUid: (d.data()['studentUid'] ?? '').toString(), notifyTitle: action.notifyTitle, notifyMessage: action.notifyMessage);
        }
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Éléments en attente approuvés')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _roleSheet(FirebaseFirestore db, String id, Map<String, dynamic> data, String uid, String univ) async {
    try {
      final role = await showModalBottomSheet<String>(context: context, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final r in ['student','delegate','teacher','admin']) ListTile(title: Text(r), onTap: () => Navigator.pop(c, r))])));
      if (role == null) return;
      await applyCampusValidation(db: db, collection: 'users', docId: id, patch: {'role': role}, actorUniversityId: univ, actorUid: uid);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Rôle mis à jour : $role')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); }
  }

  Future<void> _cursusSheet(FirebaseFirestore db, String id, Map<String, dynamic> data, String uid, String univ) async {
    try {
      final result = await showCampusCursusEditorSheet(context, universityId: univ, initialData: data);
      if (result == null) return;
      await applyCampusValidation(db: db, collection: 'users', docId: id, patch: result, actorUniversityId: univ, actorUid: uid);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cursus mis à jour')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); }
  }

  String _label(String c) => switch (c) {
    'academic_enrollments' => 'Inscriptions', 'users' => 'Comptes', 'tuition_payments' => 'Paiements', 'academic_submissions' => 'Rendus', 'academic_grades' => 'Notes', 'academic_courses' => 'Cours', 'academic_schedules' => 'Emplois du temps', 'academic_assignments' => 'Devoirs', 'attendance_records' => 'Présences', 'attendance_sessions' => 'Séances d\'appel', 'classrooms' => 'Salles', 'scholarships' => 'Bourses', 'academic_library' => 'Bibliothèque', _ => c,
  };
}

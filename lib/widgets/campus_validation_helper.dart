import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/uy1_catalog.dart';
import '../theme/app_theme.dart';

class CampusValidationAction {
  const CampusValidationAction({required this.id, required this.label, required this.isPositive, required this.isDanger, required this.patch, required this.notifyTitle, required this.notifyMessage});
  final String id, label, notifyTitle, notifyMessage;
  final bool isPositive, isDanger;
  final Map<String, dynamic> patch;
}

const Set<String> campusUserUpdateKeys = {'displayName','firstName','lastName','phone','photoUrl','facultyId','programId','level','studentNumber','role','status'};
const Set<String> _publishedCollections = {'academic_courses','academic_schedules','academic_assignments'};

bool isPendingValidationDoc(String collection, Map<String, dynamic> data) {
  final status = (data['status'] ?? '').toString().trim().toLowerCase();
  return const {'pending', 'submitted', 'draft'}.contains(status) ||
      (_publishedCollections.contains(collection) && data['isPublished'] == false);
}

List<CampusValidationAction> validationActionsFor(String collection, Map<String, dynamic> data, String docId, String actorRole, String actorUid) {
  final role = actorRole.trim().toLowerCase();
  final admin = role == 'admin';
  final teacher = role == 'teacher';
  final delegate = role == 'delegate';
  final self = collection == 'users' && (docId == actorUid || (data['uid'] ?? '').toString() == actorUid);
  if (self) return const [];
  late final List<(String,String,String,bool,bool)> options;
  switch (collection) {
    case 'users': if (!admin) return const []; options=[('active','Activer','status',true,false),('suspended','Suspendre','status',false,true)]; break;
    case 'academic_enrollments': if(!admin)return const []; options=[('approved','Approuver','status',true,false),('rejected','Rejeter','status',false,true),('pending','En attente','status',false,false)]; break;
    case 'tuition_payments': if(!admin)return const []; options=[('paid','Valider paiement','status',true,false),('overdue','En retard','status',false,true),('rejected','Rejeter','status',false,true)]; break;
    case 'academic_grades': if(!(admin||teacher))return const []; options=[('validated','Valider','status',true,false),('published','Publier','status',true,false),('draft','Brouillon','status',false,false)]; break;
    case 'academic_submissions': if(!(admin||teacher))return const []; options=[('validated','Valider rendu','status',true,false),('late','En retard','status',false,true),('rejected','Rejeter','status',false,true)]; break;
    case 'academic_courses': case 'academic_schedules': case 'academic_assignments': if(!(admin||teacher))return const []; options=[('published','Publier','isPublished',true,false),('draft','Dépublier','isPublished',false,false)]; break;
    case 'attendance_records': if(!(admin||teacher||delegate))return const []; options=[('present','Présent','status',true,false),('late','En retard','status',false,false),('absent','Absent','status',false,true)]; break;
    case 'attendance_sessions': if(!(admin||teacher||delegate))return const []; options=[('validated','Valider / Clôturer','status',true,false),('active','Réouvrir','status',false,false)]; break;
    case 'classrooms': if(!admin)return const []; options=[('active','Activer','status',true,false),('suspended','Suspendre','status',false,true)]; break;
    case 'scholarships': case 'academic_library': if(!admin)return const []; options=[('published','Publier','status',true,false),('active','Activer','status',true,false),('archived','Archiver','status',false,true)]; break;
    default: return const [];
  }
  return [for(final o in options)
    if (o.$3 == 'isPublished'
        ? (o.$1 == 'published' ? data['isPublished'] != true : data['isPublished'] == true)
        : (data[o.$3] ?? '').toString().trim().toLowerCase() != o.$1)
      CampusValidationAction(id:o.$1,label:o.$2,isPositive:o.$4,isDanger:o.$5,
        patch: o.$3 == 'isPublished' ? {'isPublished':o.$1=='published','status':o.$1} : {o.$3:o.$1},
        notifyTitle:o.$2,notifyMessage:'Votre dossier a été mis à jour : ${o.$2}.')];
}

Future<void> applyCampusValidation({required FirebaseFirestore db, required String collection, required String docId, required Map<String, dynamic> patch, required String actorUniversityId, required String actorUid, String? recipientUid, String? notifyTitle, String? notifyMessage}) async {
  final normalizedCollection = collection.trim();
  final safePatch = Map<String, dynamic>.from(patch);
  if (normalizedCollection == 'users' && (!campusUserUpdateKeys.containsAll(safePatch.keys) || safePatch.keys.any((k) => const {'universityId','uid','email'}.contains(k)))) throw ArgumentError('Champs utilisateur non autorisés');
  if (normalizedCollection == 'users' && (safePatch['status']?.toString().toLowerCase() == 'suspended' || safePatch.containsKey('role'))) {
    final snapshot = await db.collection(normalizedCollection).doc(docId).get();
    if (docId == actorUid || snapshot.data()?['uid'] == actorUid) throw StateError('Vous ne pouvez pas modifier votre propre rôle ou suspendre votre compte.');
  }
  if ((normalizedCollection == 'scholarships' || normalizedCollection == 'academic_library') && safePatch['isPublished'] == false) throw ArgumentError('La dépublication est interdite pour cette collection');
  safePatch['updatedAt'] = FieldValue.serverTimestamp();
  await db.collection(normalizedCollection).doc(docId).update(safePatch);
  if (recipientUid != null && recipientUid.isNotEmpty && notifyTitle != null && notifyTitle.isNotEmpty) {
    try { await db.collection('notifications').add({'recipientUid':recipientUid,'universityId':actorUniversityId,'title':notifyTitle,'message':notifyMessage ?? '', 'createdAt':FieldValue.serverTimestamp(),'read':false,'createdBy':actorUid}); } catch (_) { /* Notification best effort. */ }
  }
}

Future<Map<String, String>?> showCampusCursusEditorSheet(BuildContext context, {required String universityId, required Map<String, dynamic> initialData}) =>
    showModalBottomSheet<Map<String, String>>(context: context, isScrollControlled: true, builder: (_) => _CampusCursusEditor(universityId: universityId, initialData: initialData));

class _CampusCursusEditor extends StatefulWidget {
  const _CampusCursusEditor({required this.universityId, required this.initialData});
  final String universityId;
  final Map<String, dynamic> initialData;
  @override State<_CampusCursusEditor> createState() => _CampusCursusEditorState();
}

class _CampusCursusEditorState extends State<_CampusCursusEditor> {
  late final Uy1University university;
  late Uy1Faculty faculty;
  late Uy1Program program;
  late String level;
  late final TextEditingController studentNumber;

  @override void initState() {
    super.initState();
    university = campusUniversities.isEmpty ? const Uy1University(id: '', name: 'Université', faculties: []) :
      findUniversity(widget.universityId);
    final faculties = university.faculties;
    faculty = faculties.isEmpty ? const Uy1Faculty(id: '', name: 'Faculté', programs: []) :
      findFaculty(university.id, (widget.initialData['facultyId'] ?? '').toString());
    final programs = faculty.programs;
    program = programs.isEmpty ? const Uy1Program(id: '', name: 'Filière', levels: ['L1']) :
      findProgram(university.id, faculty.id, (widget.initialData['programId'] ?? '').toString());
    final initialLevel = (widget.initialData['level'] ?? '').toString();
    level = program.levels.isEmpty ? 'L1' : (program.levels.contains(initialLevel) ? initialLevel : program.levels.first);
    studentNumber = TextEditingController(text: (widget.initialData['studentNumber'] ?? '').toString());
  }

  @override void dispose() { studentNumber.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final faculties = university.faculties;
    final programs = faculty.programs.isEmpty ? [program] : faculty.programs;
    final levels = program.levels.isEmpty ? const ['L1'] : program.levels;
    return SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.viewInsetsOf(context).bottom + 16), child: Material(color: dark ? AppColors.darkSurface : AppColors.cardWhite, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Modifier le cursus', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textColor)),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(key: const ValueKey('campus-faculty'), value: faculty.id, isExpanded: true, decoration: const InputDecoration(labelText: 'Faculté'), items: faculties.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name, overflow: TextOverflow.ellipsis))).toList(), onChanged: faculties.isEmpty ? null : (value) { if (value == null) return; final newFaculty = findFaculty(university.id, value); if (newFaculty.programs.isEmpty) return; final newProgram = newFaculty.programs.first; setState(() { faculty = newFaculty; program = newProgram; level = newProgram.levels.isEmpty ? 'L1' : newProgram.levels.first; }); }),
      DropdownButtonFormField<String>(key: ValueKey('campus-program-${faculty.id}'), value: program.id, isExpanded: true, decoration: const InputDecoration(labelText: 'Filière'), items: programs.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(), onChanged: programs.isEmpty ? null : (value) { if (value == null) return; final newProgram = findProgram(university.id, faculty.id, value); if (newProgram.levels.isEmpty) return; setState(() { program = newProgram; level = newProgram.levels.isEmpty ? 'L1' : newProgram.levels.first; }); }),
      DropdownButtonFormField<String>(key: ValueKey('campus-level-${program.id}'), value: level, isExpanded: true, decoration: const InputDecoration(labelText: 'Niveau'), items: levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(), onChanged: levels.isEmpty ? null : (value) { if (value != null) setState(() => level = value); }),
      TextFormField(controller: studentNumber, decoration: const InputDecoration(labelText: 'Matricule')),
      const SizedBox(height: 12),
      Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')), FilledButton(onPressed: faculties.isEmpty || faculty.programs.isEmpty ? null : () => Navigator.pop(context, {'facultyId': faculty.id, 'programId': program.id, 'level': level, 'studentNumber': studentNumber.text.trim()}), child: const Text('Enregistrer'))]),
    ]))));
  }
}

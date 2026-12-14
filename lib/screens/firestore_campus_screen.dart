import 'dart:ui' show FontFeature;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/campus_timetable_views.dart';
import '../widgets/campus_validation_helper.dart';

/// Écran de lecture Firestore pour les collections du contrat campus.
/// Interface aérée (Light/Dark), filtres alignés sur `firestore.rules`,
/// recherche effaçable, compteur en direct et fiche détaillée au toucher.
class FirestoreCampusScreen extends ConsumerStatefulWidget {
  const FirestoreCampusScreen({super.key, required this.title, required this.collection});

  final String title;
  final String collection;

  @override
  ConsumerState<FirestoreCampusScreen> createState() => _FirestoreCampusScreenState();
}

class _FirestoreCampusScreenState extends ConsumerState<FirestoreCampusScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _search = '';
  String _scheduleView = 'day';
  String _sortKey = 'default';
  bool _sortDescending = false;
  String _faculty = '', _program = '', _level = '', _type = '', _kind = '', _status = '';
  bool _optionalOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBackground : AppColors.background;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.cardWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.inputBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    if (user == null) {
      return _MessagePage(
        title: widget.title,
        headline: 'Connexion requise',
        message: 'Connectez-vous avec votre compte universitaire pour accéder aux données du campus.',
      );
    }
    if (user.status != 'active') {
      return _MessagePage(
        title: widget.title,
        headline: user.status == 'pending' ? 'Validation en attente' : 'Compte inactif',
        message: user.status == 'pending'
            ? 'Votre profil étudiant attend la validation de votre établissement.'
            : 'Votre profil campus n’est pas actif. Contactez l’administration.',
        showMascot: user.status == 'pending',
      );
    }

    final query = _buildQuery(ref.watch(firestoreProvider), widget.collection, user);
    if (query == null) {
      return _MessagePage(
        title: widget.title,
        headline: 'Accès restreint',
        message: 'Cette vue n’est pas disponible pour votre rôle campus.',
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: borderColor),
        ),
        title: Row(
          children: [
            Image.asset(
              _iconAssetForCollection(widget.collection),
              width: 28,
              height: 28,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if ((user.universityId ?? '').toString().isNotEmpty)
                    Text(
                      'Campus · ${user.universityId}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: textMuted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _search = value.trim().toLowerCase()),
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Rechercher dans ${widget.title.toLowerCase()}…',
                hintStyle: TextStyle(fontSize: 13.5, color: textMuted),
                prefixIcon: Icon(Icons.search_rounded, size: 20, color: textMuted),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        tooltip: 'Effacer la recherche',
                        icon: Icon(Icons.close_rounded, size: 18, color: textMuted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _search = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: surfaceColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFF3B82F6) : AppColors.primaryBlue,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _EmptyState(
                    headline: 'Lecture Firestore impossible',
                    message: 'Vérifiez la connexion réseau et les règles de sécurité (${snapshot.error}).',
                    isError: true,
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryBlue, strokeWidth: 2.5),
                  );
                }
                final allDocs = snapshot.data?.docs ?? const [];
                var docs = _search.isEmpty
                    ? allDocs
                    : allDocs.where((d) => d.data().toString().toLowerCase().contains(_search)).toList();
                docs = docs.where((d) {
                  final x=d.data();
                  if (_faculty.isNotEmpty && (x['facultyId']??x['facultyCode']??'').toString()!=_faculty) return false;
                  if (_program.isNotEmpty && (x['programId']??x['programCode']??'').toString()!=_program) return false;
                  if (_level.isNotEmpty && (x['level']??'').toString()!=_level) return false;
                  if (_type.isNotEmpty && (x['type']??'').toString().toUpperCase()!=_type) return false;
                  if (_kind.isNotEmpty && (x['kind']??'').toString()!=_kind) return false;
                  if (_status.isNotEmpty && (x['status']??'').toString()!=_status) return false;
                  if (_optionalOnly && x['isOptional']!=true) return false;
                  return true;
                }).toList();
                String sortField(Map<String,dynamic> x) => switch (_sortKey) {
                  'title' => _first(x,const ['title','courseName','name','courseCode'],'').toLowerCase(),
                  'classroom' => _first(x,const ['classroom','classroomName','room','code'],'').toLowerCase(),
                  'status' => (x['status']??'').toString(),
                  'schedule' => extractScheduleSlot(x)['startMinutes'].toString().padLeft(5,'0'),
                  _ => '',
                };
                if (_sortKey != 'default') {
                  docs.sort((a, b) {
                    final left = a.data();
                    final right = b.data();
                    int result;
                    if (_sortKey == 'capacity') {
                      result = (double.tryParse((left['capacity'] ?? '').toString()) ?? 0)
                          .compareTo(double.tryParse((right['capacity'] ?? '').toString()) ?? 0);
                    } else if (_sortKey == 'schedule') {
                      final leftDay = weekdayIndex(left['day']?.toString());
                      final rightDay = weekdayIndex(right['day']?.toString());
                      result = (leftDay < 0 ? 7 : leftDay).compareTo(rightDay < 0 ? 7 : rightDay);
                      if (result == 0) {
                        final leftSlot = extractScheduleSlot(left);
                        final rightSlot = extractScheduleSlot(right);
                        result = (leftSlot['startMinutes'] as int).compareTo(rightSlot['startMinutes'] as int);
                        if (result == 0) result = (leftSlot['endMinutes'] as int).compareTo(rightSlot['endMinutes'] as int);
                      }
                    } else {
                      result = sortField(left).compareTo(sortField(right));
                    }
                    return _sortDescending ? -result : result;
                  });
                }

                if (docs.isEmpty) {
                  return Column(children: [
                    Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: _buildFilters(allDocs.map((d) => d.data()).toList())),
                    Expanded(child: _EmptyState(
                      headline: _search.isEmpty ? 'Aucune donnée disponible' : 'Aucun résultat',
                      message: _search.isEmpty
                          ? 'Aucun document Firestore n’est encore publié pour ${widget.title.toLowerCase()}.'
                          : 'Aucun élément ne correspond à « $_search ». Effacez la recherche ou réinitialisez les filtres.',
                    )),
                  ]);
                }

                return Column(
                  children: [
                    if (widget.collection == 'academic_schedules')
                      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:Row(children:[SegmentedButton<String>(segments:const[ButtonSegment(value:'day',label:Text('Par jour')),ButtonSegment(value:'matrix',label:Text('Tableau'))],selected:{_scheduleView},onSelectionChanged:(v)=>setState(()=>_scheduleView=v.first)),const Spacer(),IconButton(tooltip:'Trier',onPressed:()=>_showSortPicker(context),icon:const Icon(Icons.sort)),ChoiceChip(label:Text(_sortDescending?'↓':'↑'),selected:_sortDescending,onSelected:(v)=>setState(()=>_sortDescending=v))])),
                    if (widget.collection != 'academic_schedules')
                      Align(alignment:Alignment.centerRight,child:Padding(padding:const EdgeInsets.only(right:12),child:Wrap(crossAxisAlignment:WrapCrossAlignment.center,children:[TextButton.icon(onPressed:()=>_showSortPicker(context),icon:const Icon(Icons.sort,size:18),label:Text(_sortKey=='default'?'Trier':_sortKey)),ChoiceChip(label:Text(_sortDescending?'↓':'↑'),selected:_sortDescending,onSelected:(v)=>setState(()=>_sortDescending=v))]))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(
                        children: [
                          Text(
                            _search.isEmpty
                                ? '${docs.length} document${docs.length > 1 ? 's' : ''}'
                                : '${docs.length} sur ${allDocs.length} documents',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),const SizedBox(height:8),_buildFilters(allDocs.map((d)=>d.data()).toList()),]),
                    ),
                    if (widget.collection=='academic_schedules' && _scheduleView=='day')
                      _scheduleList(docs, context)
                    else if (widget.collection=='academic_schedules' && _scheduleView=='matrix')
                      Expanded(child: Builder(builder: (context) { final items = docs.map((doc) => doc.data()).toList(); return WeeklyTimetableTable(items: items, onTap: (data) { final index = items.indexWhere((item) => identical(item, data)); if (index < 0) return; final doc = docs[index]; _showDetailSheet(context, _first(data, const ['courseName', 'courseCode'], 'Séance'), doc.id, data, data['status']?.toString()); }); }))
                    else Expanded(
                      child: ListView.separated(
                        padding: AppInsets.pageList,
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data();
                          final heading = _first(
                            data,
                            const ['title', 'name', 'courseName', 'courseCode', 'code', 'displayName'],
                            doc.id,
                          );
                          final subtitle = _first(
                            data,
                            const ['description', 'day', 'date', 'startTime', 'facultyId', 'programId'],
                            '',
                          );
                          final status = data['status'] is String ? data['status'].toString() : null;

                          if(widget.collection=='academic_schedules') return ScheduleSessionCard(data:data,onTap:()=>_showDetailSheet(context,heading,doc.id,data,status));
                          if(widget.collection=='academic_courses'||widget.collection=='classrooms') return _catalogCard(context,doc.id,data,heading,status,surfaceColor,borderColor,textPrimary,textSecondary);
                          return Material(
                            color: surfaceColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: borderColor),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _showDetailSheet(context, heading, doc.id, data, status),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            heading,
                                            softWrap: true,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: textPrimary,
                                            ),
                                          ),
                                          if (subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              subtitle,
                                              maxLines: 4,
                                              softWrap: true,
                                              style: TextStyle(fontSize: 13, color: textSecondary, height: 1.35),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (status != null && status.isNotEmpty) ...[
                                      const SizedBox(width: 10),
                                      _StatusPill(status: status),
                                    ],
                                  ],
                                ), if (validationActionsFor(widget.collection, data, doc.id, user.role, user.uid).isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: [for (final action in validationActionsFor(widget.collection, data, doc.id, user.role, user.uid)) ActionChip(label: Text(action.label), onPressed: () async { try { await applyCampusValidation(db: ref.read(firestoreProvider), collection: widget.collection, docId: doc.id, patch: action.patch, actorUniversityId: user.universityId, actorUid: user.uid, recipientUid: (data['studentUid'] ?? data['uid'])?.toString(), notifyTitle: action.notifyTitle, notifyMessage: action.notifyMessage); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${action.label} effectué'))); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); } })]), if(widget.collection=='users' && doc.id!=user.uid && data['uid']!=user.uid && user.role.trim().toLowerCase()=='admin') Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>_showUserManagement(context,doc.id,data,user.uid,user.universityId),icon:const Icon(Icons.manage_accounts),label:const Text('Gérer le compte')))]),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _scheduleList(List<QueryDocumentSnapshot<Map<String,dynamic>>> docs, BuildContext context) {
    final items = docs.map((doc) => (doc: doc, data: doc.data())).toList();
    final data = items.map((item) => item.data).toList();
    final visible = items.where((item) => _day == 'Tous' || weekdayIndex(item.data['day']?.toString()) == weekdayIndex(_day)).toList();
    return Expanded(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 4, 0, 8), child: ScheduleStatsBanner(items: data)),
      SizedBox(height: 52, child: ScheduleDayPillsBar(items: data, selected: _day, onSelected: (value) => setState(() => _day = value))),
      Expanded(child: ListView.separated(
        padding: AppInsets.pageList,
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = visible[index];
          final session = item.data;
          final doc = item.doc;
          return ScheduleSessionCard(
            data: session,
            onTap: () => _showDetailSheet(context, _first(session, const ['courseName', 'courseCode'], 'Séance'), doc.id, session, session['status']?.toString()),
          );
        },
      )),
    ]));
  }

  String _day='Tous';

  Widget _buildFilters(List<Map<String,dynamic>> items) {
    final showCursus=widget.collection=='academic_schedules'||widget.collection=='academic_courses'||widget.collection=='classrooms';
    final statuses=items.map((x)=>(x['status']??'').toString()).where((x)=>x.isNotEmpty).toSet().toList();
    final kinds=items.map((x)=>(x['kind']??'').toString()).where((x)=>x.isNotEmpty).toSet().toList();
    final faculties = items.map((x) => (x['facultyId'] ?? x['facultyCode'] ?? '').toString()).where((x) => x.isNotEmpty).toSet().toList()..sort();
    final facultyItems = items.where((x) => _faculty.isEmpty || (x['facultyId'] ?? x['facultyCode'] ?? '').toString() == _faculty).toList();
    final programs = facultyItems.map((x) => (x['programId'] ?? x['programCode'] ?? '').toString()).where((x) => x.isNotEmpty).toSet().toList()..sort();
    final programItems = facultyItems.where((x) => _program.isEmpty || (x['programId'] ?? x['programCode'] ?? '').toString() == _program).toList();
    final levels = programItems.map((x) => (x['level'] ?? '').toString()).where((x) => x.isNotEmpty).toSet().toList()..sort();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      if(showCursus) ...[_filterDrop('Faculté',_faculty,faculties,(v){_faculty=v;_program='';_level='';}),_filterDrop('Filière',_program,programs,(v){_program=v;_level='';}),_filterDrop('Niveau',_level,levels,(v)=>_level=v)],
      if(widget.collection=='academic_schedules') _filterDrop('Type',_type,['CM','TD','TP'],(v)=>_type=v),
      if(widget.collection=='classrooms') _filterDrop('Catégorie',_kind,kinds,(v)=>_kind=v),
      if(statuses.length>1) _filterDrop('Statut',_status,statuses,(v)=>_status=v),
      if(widget.collection=='academic_courses'||widget.collection=='academic_schedules') FilterChip(label:const Text('Optionnelles'),selected:_optionalOnly,onSelected:(v)=>setState(()=>_optionalOnly=v)),
    ])),if(_faculty.isNotEmpty||_program.isNotEmpty||_level.isNotEmpty||_type.isNotEmpty||_kind.isNotEmpty||_status.isNotEmpty||_optionalOnly) Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>setState((){_faculty=_program=_level=_type=_kind=_status='';_optionalOnly=false;}),icon:const Icon(Icons.close,size:16),label:const Text('Réinitialiser')))]);
  }
  Widget _filterDrop(String label,String value,List<String> options,ValueChanged<String> onChanged)=>Padding(padding:const EdgeInsets.only(right:6),child:PopupMenuButton<String>(onSelected:(v)=>setState(()=>onChanged(v=='Tous'?'':v)),itemBuilder:(_)=>[const PopupMenuItem(value:'Tous',child:Text('Tous')),for(final o in options)PopupMenuItem(value:o,child:Text(o))],child:Chip(label:Text('$label${value.isEmpty?'':' · $value'}'),avatar:const Icon(Icons.expand_more,size:17))));

  Future<void> _showSortPicker(BuildContext context) async {final k=await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[for(final e in const {'default':'Ordre par défaut','schedule':'Horaire','title':'Intitulé','classroom':'Salle','capacity':'Capacité','status':'Statut'}.entries)ListTile(title:Text(e.value),trailing:_sortKey==e.key?const Icon(Icons.check,color:AppColors.primaryBlue):null,onTap:()=>Navigator.pop(ctx,e.key))])));if(k!=null)setState(()=>_sortKey=k);}

  Widget _catalogCard(BuildContext context,String id,Map<String,dynamic> d,String heading,String? status,Color surface,Color border,Color primary,Color secondary){
    final room=widget.collection=='classrooms';final code=_first(d,const['courseCode','code'],'');final title=room?_first(d,const['name','title'],'Salle'): _first(d,const['courseName','title'],heading);
    final details=room?[d['kind'],d['capacity']==null?null:'${d['capacity']} places',d['building'],d['facultyId']]:[d['teachers']??d['teacherName'],[d['facultyId'],d['programId'],d['level']].where((x)=>x!=null&&x.toString().isNotEmpty).join(' · '),[d['academicYear'],d['semester']].where((x)=>x!=null&&x.toString().isNotEmpty).join(' · ')];
    return Card(color:surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:border)),clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>_showDetailSheet(context,title,id,d,status),child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[if(code.isNotEmpty)Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:AppColors.primary50,borderRadius:BorderRadius.circular(8)),child:Text(code,style:const TextStyle(color:AppColors.primaryBlue,fontWeight:FontWeight.w700,fontSize:12))),const Spacer(),if(status!=null&&status.isNotEmpty)_StatusPill(status:status)]),const SizedBox(height:8),Row(children:[Expanded(child:Text(title,style:TextStyle(fontSize:16,fontWeight:FontWeight.w700,color:primary))),if(d['isOptional']==true&&!room)const _StatusPill(status:'Optionnelle')]),for(final value in details)if(value!=null&&value.toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:5),child:Text(value.toString(),style:TextStyle(fontSize:12,color:secondary))), Builder(builder: (ctx) { final user = ref.read(currentUserProvider); if (user == null) return const SizedBox.shrink(); final actions = validationActionsFor(widget.collection, d, id, user.role, user.uid); if (actions.isEmpty) return const SizedBox.shrink(); return Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final action in actions) ActionChip(label: Text(action.label), onPressed: () async { try { await applyCampusValidation(db: ref.read(firestoreProvider), collection: widget.collection, docId: id, patch: action.patch, actorUniversityId: user.universityId, actorUid: user.uid, recipientUid: (d['studentUid'] ?? d['uid'])?.toString(), notifyTitle: action.notifyTitle, notifyMessage: action.notifyMessage); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${action.label} effectué'))); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec : $e'))); } })])); }),]))));
  }

  void _showDetailSheet(
    BuildContext context,
    String heading,
    String docId,
    Map<String, dynamic> data,
    String? status,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.cardWhite;
    final mutedSurface = isDark ? AppColors.darkSurfaceMuted : AppColors.divider;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    const labels = <String,String>{
      'day':'Jour','date':'Date','startTime':'Début','startsAt':'Début','endTime':'Fin','endsAt':'Fin','timeRange':'Horaire','schedule':'Horaire',
      'classroom':'Salle','classroomName':'Salle','room':'Salle','teacher':'Enseignant(s)','teachers':'Enseignant(s)','teacherName':'Enseignant(s)',
      'courseCode':'Code UE','code':'Code UE','courseName':'Intitulé','title':'Intitulé','type':'Type','group':'Groupe','capacity':'Capacité','building':'Bâtiment','kind':'Catégorie',
      'facultyId':'Faculté','facultyCode':'Faculté','programId':'Filière','programCode':'Filière','level':'Niveau','academicYear':'Année académique','year':'Année académique','semester':'Semestre','edition':'Édition','status':'Statut','description':'Description','source':'Source officielle','sourceUrl':'Source officielle','isOptional':'Optionnelle','isPublished':'Publication',
    };
    const ignored = {
      'id',
      'uid',
      'studentUid',
      'universityId',
      'photoUrl',
      'fileUrl',
      'createdAt','updatedAt','createdBy','updatedBy',
    };
    final entries = data.entries
        .where((e) => !ignored.contains(e.key) && e.value != null && e.value.toString().trim().isNotEmpty)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: textMuted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      heading,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: textPrimary),
                    ),
                  ),
                  if (status != null && status.isNotEmpty) _StatusPill(status: status),
                ],
              ),
              const SizedBox(height: 4),
              Text('ID : $docId', style: TextStyle(fontSize: 11, color: textMuted)),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.5),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final e = entries[i];
                    final val = e.value is Timestamp
                        ? (e.value as Timestamp).toDate().toLocal().toString().split('.').first
                        : e.value.toString();
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: mutedSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(labels[e.key] ?? 'Métadonnée', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textMuted)),
                          const SizedBox(height: 2),
                          Text(val, style: TextStyle(fontSize: 13.5, color: textPrimary)),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Builder(builder: (context) {
                final user = ref.read(currentUserProvider);
                if (user == null) return const SizedBox.shrink();
                final actions = validationActionsFor(widget.collection, data, docId, user.role, user.uid);
                final isOtherUser = widget.collection == 'users' && docId != user.uid && data['uid'] != user.uid && user.role.trim().toLowerCase() == 'admin';
                if (actions.isEmpty && !isOtherUser) return const SizedBox.shrink();
                return Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 6, runSpacing: 8, children: [for (final action in actions) FilledButton.tonal(onPressed: () async { Navigator.pop(ctx); try { await applyCampusValidation(db: ref.read(firestoreProvider), collection: widget.collection, docId: docId, patch: action.patch, actorUniversityId: user.universityId, actorUid: user.uid, recipientUid: (data['studentUid'] ?? data['uid'])?.toString(), notifyTitle: action.notifyTitle, notifyMessage: action.notifyMessage); if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text('${action.label} effectué'))); } catch (e) { if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text('Échec : $e'))); } }, child: Text(action.label)), if (isOtherUser) FilledButton.tonalIcon(onPressed: () { Navigator.pop(ctx); _showUserManagement(this.context, docId, data, user.uid, user.universityId); }, icon: const Icon(Icons.manage_accounts), label: const Text('Gérer le compte'))]));
              }),
            ],
          ),
        ),
      ),
    );
  }

  Query<Map<String, dynamic>>? _buildQuery(FirebaseFirestore db, String collection, dynamic user) {
    Query<Map<String, dynamic>> q = db.collection(collection);
    final role = (user.role ?? 'student').toString().toLowerCase();
    final isStaff = role == 'admin' || role == 'teacher' || role == 'delegate';
    switch (collection) {
      case 'users':
        if (role != 'admin' || user.universityId.isEmpty) return null;
        q = q.where('universityId', isEqualTo: user.universityId);
        break;
      case 'academic_courses':
      case 'academic_schedules':
      case 'academic_assignments':
        if (user.universityId.isEmpty) return null;
        q = q.where('universityId', isEqualTo: user.universityId);
        if (!isStaff) {
          q = q.where('isPublished', isEqualTo: true);
          if (user.programId.isNotEmpty) q = q.where('programId', isEqualTo: user.programId);
          if (user.level.isNotEmpty) q = q.where('level', isEqualTo: user.level);
        }
        break;
      case 'academic_enrollments':
      case 'academic_submissions':
      case 'academic_grades':
      case 'attendance_records':
        if (user.isSuperAdmin) break;
        if (isStaff) {
          if (user.universityId.isEmpty) return null;
          q = q.where('universityId', isEqualTo: user.universityId);
        } else {
          q = q.where('studentUid', isEqualTo: user.uid);
        }
        break;
      case 'tuition_payments':
        if (user.isSuperAdmin) break;
        if (role == 'admin') {
          if (user.universityId.isEmpty) return null;
          q = q.where('universityId', isEqualTo: user.universityId);
        } else if (role == 'student') {
          q = q.where('studentUid', isEqualTo: user.uid);
        } else {
          return null;
        }
        break;
      case 'classrooms':
      case 'attendance_sessions':
        if (user.universityId.isEmpty) return null;
        q = q.where('universityId', isEqualTo: user.universityId);
        break;
      case 'notifications':
        q = q.where('recipientUid', isEqualTo: user.uid);
        break;
      case 'academic_library':
      case 'scholarships':
        if (user.universityId.isEmpty) return null;
        q = q.where('universityId', isEqualTo: user.universityId).where('isPublished', isEqualTo: true);
        break;
      default:
        return null;
    }
    final limit = collection == 'users' ? 500 : collection == 'academic_schedules' || collection == 'academic_courses' ? 2500 : collection == 'classrooms' ? 250 : 100;
    return q.limit(limit);
  }

  Future<void> _showUserManagement(BuildContext context, String docId, Map<String,dynamic> data, String actorUid, String universityId) async {
    final own = docId == actorUid || data['uid'] == actorUid;
    if (own) return;
    await showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      for (final role in ['student','delegate','teacher','admin']) ListTile(title: Text('Rôle · $role'), onTap: () async { Navigator.pop(ctx); await _saveUserPatch(docId, {'role': role}, actorUid, universityId); }),
      ListTile(leading: const Icon(Icons.school_outlined), title: const Text('Éditer cursus'), onTap: () async { Navigator.pop(ctx); final patch = await showCampusCursusEditorSheet(context, universityId: universityId, initialData: data); if (patch != null) await _saveUserPatch(docId, patch, actorUid, universityId); }),
    ])));
  }

  Future<void> _saveUserPatch(String id, Map<String,dynamic> patch, String actorUid, String universityId) async { try { await applyCampusValidation(db: ref.read(firestoreProvider), collection:'users',docId:id,patch:patch,actorUniversityId:universityId,actorUid:actorUid); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Compte mis à jour'))); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Échec : $e'))); } }

  String _first(Map<String, dynamic> values, List<String> keys, String fallback) {
    for (final key in keys) {
      final value = values[key];
      if (value != null && value.toString().trim().isNotEmpty) return value.toString();
    }
    return fallback;
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = status.toLowerCase();
    Color bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    Color fg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    if (const {'active', 'approved', 'paid', 'present', 'published', 'validated'}.contains(s)) {
      bg = isDark ? const Color(0xFF042F2E) : const Color(0xFFF0FDFA);
      fg = isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E);
    } else if (const {'pending', 'late', 'submitted', 'draft'}.contains(s)) {
      bg = isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB);
      fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
    } else if (const {'suspended', 'rejected', 'absent', 'overdue'}.contains(s)) {
      bg = isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2);
      fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.headline, required this.message, this.isError = false});
  final String headline;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isError)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Image.asset('assets/mascot/uni_wave.webp', width: 96, height: 96, fit: BoxFit.contain),
              )
            else
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Icon(Icons.error_outline_rounded, size: 40, color: Color(0xFFDC2626)),
              ),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessagePage extends StatelessWidget {
  const _MessagePage({
    required this.title,
    required this.headline,
    required this.message,
    this.showMascot = false,
  });
  final String title;
  final String headline;
  final String message;
  final bool showMascot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.cardWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
      body: _EmptyState(headline: headline, message: message, isError: !showMascot),
    );
  }
}

String _iconAssetForCollection(String collection) {
  switch (collection) {
    case 'academic_courses':
      return 'assets/icons/nav/courses.png';
    case 'academic_schedules':
      return 'assets/icons/nav/schedule.png';
    case 'academic_enrollments':
      return 'assets/icons/nav/inscriptions.png';
    case 'academic_assignments':
    case 'academic_submissions':
      return 'assets/icons/nav/assignments.png';
    case 'academic_grades':
      return 'assets/icons/nav/grades.png';
    case 'attendance_records':
      return 'assets/icons/nav/attendance.png';
    case 'attendance_sessions':
      return 'assets/icons/nav/coordination.png';
    case 'classrooms':
      return 'assets/icons/nav/rooms.png';
    case 'academic_library':
      return 'assets/icons/nav/library.png';
    case 'notifications':
      return 'assets/icons/nav/notifications.png';
    case 'scholarships':
      return 'assets/icons/nav/bourses.png';
    case 'tuition_payments':
      return 'assets/icons/nav/paiements.png';
    case 'users':
      return 'assets/icons/nav/students.png';
    default:
      return 'assets/icons/nav/dashboard.png';
  }
}

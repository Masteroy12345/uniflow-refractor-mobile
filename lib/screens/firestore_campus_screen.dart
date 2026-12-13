import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_campus_repository.dart';
import '../providers/providers.dart';
import '../theme/app_theme.dart';

/// Écran de lecture Firestore pour les collections du contrat campus.
/// Interface aérée, filtres alignés sur `firestore.rules`, et erreurs visibles.
class FirestoreCampusScreen extends ConsumerStatefulWidget {
  const FirestoreCampusScreen({super.key, required this.title, required this.collection});

  final String title;
  final String collection;

  @override
  ConsumerState<FirestoreCampusScreen> createState() => _FirestoreCampusScreenState();
}

class _FirestoreCampusScreenState extends ConsumerState<FirestoreCampusScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
                letterSpacing: -0.2,
              ),
            ),
            if ((user.universityId ?? '').toString().isNotEmpty)
              Text(
                'Campus · ${user.universityId}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              onChanged: (value) => setState(() => _search = value.trim().toLowerCase()),
              style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
              decoration: InputDecoration(
                hintText: 'Rechercher dans ${widget.title.toLowerCase()}…',
                hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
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
                final docs = _search.isEmpty
                    ? allDocs
                    : allDocs.where((d) => d.data().toString().toLowerCase().contains(_search)).toList();

                if (docs.isEmpty) {
                  return _EmptyState(
                    headline: _search.isEmpty ? 'Aucune donnée disponible' : 'Aucun résultat',
                    message: _search.isEmpty
                        ? 'Aucun document Firestore n’est encore publié pour ${widget.title.toLowerCase()}.'
                        : 'Aucun élément ne correspond à « $_search ».',
                  );
                }

                return ListView.separated(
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

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  heading,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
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
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Query<Map<String, dynamic>>? _buildQuery(FirebaseFirestore db, String collection, dynamic user) {
    Query<Map<String, dynamic>> q = db.collection(collection);
    final role = (user.role ?? 'student').toString().toLowerCase();
    final isStaff = role == 'admin' || role == 'teacher' || role == 'delegate';
    switch (collection) {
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
    return q.limit(100);
  }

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
    final s = status.toLowerCase();
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF475569);
    if (const {'active', 'approved', 'paid', 'present', 'published', 'validated'}.contains(s)) {
      bg = const Color(0xFFF0FDFA);
      fg = const Color(0xFF0F766E);
    } else if (const {'pending', 'late', 'submitted', 'draft'}.contains(s)) {
      bg = const Color(0xFFFFFBEB);
      fg = const Color(0xFFB45309);
    } else if (const {'suspended', 'rejected', 'absent', 'overdue'}.contains(s)) {
      bg = const Color(0xFFFEF2F2);
      fg = const Color(0xFFB91C1C);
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
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B), height: 1.4),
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
        ),
        body: _EmptyState(headline: headline, message: message, isError: !showMascot),
      );
}

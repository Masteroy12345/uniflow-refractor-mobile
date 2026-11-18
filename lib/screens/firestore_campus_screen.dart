import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_campus_repository.dart';
import '../providers/providers.dart';

/// Écran de lecture Firestore pour les seules collections du contrat campus.
/// Chaque requête est limitée et les erreurs de configuration/d'accès restent visibles.
class FirestoreCampusScreen extends ConsumerWidget {
  const FirestoreCampusScreen({super.key, required this.title, required this.collection});

  final String title;
  final String collection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null)
      return const _MessagePage(title: 'Campus', message: 'Connectez-vous pour accéder aux données du campus.');
    if (user.status != 'active') {
      return _MessagePage(
          title: title,
          message: user.status == 'pending'
              ? 'Votre profil étudiant attend la validation de votre établissement.'
              : 'Votre profil campus n’est pas actif. Contactez l’administration.');
    }
    final query = _buildQuery(ref.watch(firestoreProvider), collection, user);
    if (query == null)
      return _MessagePage(title: title, message: 'Cette vue n’est pas disponible pour votre rôle campus.');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return _MessagePage(
                title: title, message: 'Impossible de charger les données Firebase (${snapshot.error}).');
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data?.docs ?? const [];
          if (docs.isEmpty)
            return _MessagePage(title: title, message: 'Aucune donnée campus n’est disponible pour le moment.');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final heading =
                  _first(data, const ['title', 'name', 'courseName', 'courseCode', 'code', 'displayName'], doc.id);
              final subtitle = _first(
                  data, const ['description', 'status', 'day', 'date', 'startTime', 'facultyId', 'programId'], '');
              return Card(
                child: ListTile(
                  title: Text(heading, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: data['status'] is String ? Text(data['status'].toString()) : null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Query<Map<String, dynamic>>? _buildQuery(FirebaseFirestore db, String collection, dynamic user) {
    Query<Map<String, dynamic>> q = db.collection(collection);
    switch (collection) {
      case 'academic_courses':
      case 'academic_schedules':
      case 'academic_assignments':
        if (user.universityId.isEmpty) return null;
        q = q.where('universityId', isEqualTo: user.universityId).where('isPublished', isEqualTo: true);
        if (user.programId.isNotEmpty) q = q.where('programId', isEqualTo: user.programId);
        if (user.level.isNotEmpty) q = q.where('level', isEqualTo: user.level);
        break;
      case 'academic_enrollments':
      case 'academic_submissions':
      case 'academic_grades':
      case 'attendance_records':
      case 'tuition_payments':
        if (user.isSuperAdmin) break;
        if (user.role == 'admin') {
          if (user.universityId.isEmpty) return null;
          q = q.where('universityId', isEqualTo: user.universityId);
        } else {
          q = q.where('studentUid', isEqualTo: user.uid);
        }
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

class _MessagePage extends StatelessWidget {
  const _MessagePage({required this.title, required this.message});
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
            child: Padding(padding: const EdgeInsets.all(24), child: Text(message, textAlign: TextAlign.center))),
      );
}

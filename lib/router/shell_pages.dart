import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../screens/access_denied.dart';
import '../screens/firestore_campus_screen.dart';
import '../screens/admin_validations_screen.dart';

/// Décrit l’occupation du bord inférieur d’une page.
enum BottomEdge { free, fab, composer }

class PageArgs {
  final Map<String, String> pathParameters;
  final Map<String, String> queryParameters;
  final Object? extra;
  const PageArgs({this.pathParameters = const {}, this.queryParameters = const {}, this.extra});
  factory PageArgs.of(GoRouterState state) =>
      PageArgs(pathParameters: state.pathParameters, queryParameters: state.uri.queryParameters, extra: state.extra);
}

class ShellPage {
  final String path;
  final Widget Function(PageArgs args) builder;
  final BottomEdge Function(UniFlowRole role) _bottomEdge;
  final PageArgs sampleArgs;
  const ShellPage(
      {required this.path,
      required this.builder,
      BottomEdge Function(UniFlowRole role)? bottomEdge,
      this.sampleArgs = const PageArgs()})
      : _bottomEdge = bottomEdge ?? _free;
  BottomEdge bottomEdgeFor(UniFlowRole role) => _bottomEdge(role);
  static BottomEdge _free(UniFlowRole _) => BottomEdge.free;

  bool matches(String location) {
    final pattern = path.split('/');
    final actual = location.split('?').first.split('/');
    if (pattern.length != actual.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      if (pattern[i].startsWith(':')) {
        if (actual[i].isEmpty) return false;
      } else if (pattern[i] != actual[i]) return false;
    }
    return true;
  }

  String get samplePath =>
      path.split('/').map((s) => s.startsWith(':') ? sampleArgs.pathParameters[s.substring(1)] ?? s : s).join('/');
}

/// Pages campus dont la source de données figure explicitement dans le contrat Firebase.
final List<ShellPage> shellPages = [
  ShellPage(
      path: '/accueil',
      builder: (_) => const FirestoreCampusScreen(title: 'Accueil campus', collection: 'academic_courses')),
  ShellPage(path: '/ues', builder: (_) => const FirestoreCampusScreen(title: 'Cours', collection: 'academic_courses')),
  ShellPage(
      path: '/emploi-du-temps',
      builder: (_) => const FirestoreCampusScreen(title: 'Emploi du temps', collection: 'academic_schedules')),
  ShellPage(
      path: '/inscriptions',
      builder: (_) => const FirestoreCampusScreen(title: 'Inscriptions', collection: 'academic_enrollments')),
  ShellPage(
      path: '/presence',
      builder: (_) => const FirestoreCampusScreen(title: 'Présences', collection: 'attendance_records')),
  ShellPage(path: '/notes', builder: (_) => const FirestoreCampusScreen(title: 'Notes', collection: 'academic_grades')),
  ShellPage(
      path: '/devoirs',
      builder: (_) => const FirestoreCampusScreen(title: 'Devoirs', collection: 'academic_assignments')),
  ShellPage(
      path: '/bibliotheque',
      builder: (_) => const FirestoreCampusScreen(title: 'Bibliothèque académique', collection: 'academic_library')),
  ShellPage(
      path: '/notifications',
      builder: (_) => const FirestoreCampusScreen(title: 'Notifications', collection: 'notifications')),
  ShellPage(
      path: '/frais',
      builder: (_) => const FirestoreCampusScreen(title: 'Frais de scolarité', collection: 'tuition_payments')),
  ShellPage(
      path: '/bourses', builder: (_) => const FirestoreCampusScreen(title: 'Bourses', collection: 'scholarships')),
  ShellPage(path: '/validations', builder: (_) => const AdminValidationsScreen()),
  ShellPage(path: '/annuaire', builder: (_) => const FirestoreCampusScreen(title: 'Comptes & rôles', collection: 'users')),
  ShellPage(path: '/depots', builder: (_) => const FirestoreCampusScreen(title: 'Dépôts & rendus', collection: 'academic_submissions')),
  ShellPage(path: '/salles', builder: (_) => const FirestoreCampusScreen(title: 'Salles de cours', collection: 'classrooms')),
  ShellPage(path: '/acces-refuse', builder: (a) => AccessDeniedScreen(depuis: a.queryParameters['depuis'])),
];

ShellPage? shellPageFor(String location) {
  for (final page in shellPages) {
    if (page.matches(location)) return page;
  }
  return null;
}

BottomEdge bottomEdgeAt(String location, UniFlowRole role) =>
    shellPageFor(location)?.bottomEdgeFor(role) ?? BottomEdge.free;

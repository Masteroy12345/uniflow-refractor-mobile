import '../widgets/uni_icons.dart';

enum UniFlowRole {
  student,
  delegate,
  teacher,
  admin;

  String get label => switch (this) {
        student => 'Étudiant',
        delegate => 'Délégué',
        teacher => 'Enseignant',
        admin => 'Administrateur',
      };
  String get wireValue => name;
  bool get isStaff => this == delegate || this == teacher || this == admin;
  bool get isLearner => this == student || this == delegate;
  bool get isDelegate => this == delegate;
  bool get canIssueAttendance => isStaff;
  bool get canScanAttendance => isLearner;
  bool get isUniversity => true;
}

/// Lit uniquement les valeurs canoniques du document users/{uid}; inconnu = étudiant (principe de moindre privilège).
UniFlowRole mapRole(String? raw) => switch (raw?.trim().toLowerCase()) {
      'delegate' => UniFlowRole.delegate,
      'teacher' => UniFlowRole.teacher,
      'admin' => UniFlowRole.admin,
      _ => UniFlowRole.student,
    };

class NavDestination {
  final String path;
  final String label;
  final UniIcon icon;
  final Set<UniFlowRole> roles;
  final Set<UniFlowRole> barRoles;
  const NavDestination(
      {required this.path, required this.label, required this.icon, required this.roles, this.barRoles = const {}});
  bool allows(UniFlowRole role) => roles.contains(role);
  bool inBarFor(UniFlowRole role) => barRoles.contains(role);
}

const Set<UniFlowRole> universityRoles = {
  UniFlowRole.student,
  UniFlowRole.delegate,
  UniFlowRole.teacher,
  UniFlowRole.admin
};
const Set<UniFlowRole> everyRole = universityRoles;
const Set<UniFlowRole> _learners = {UniFlowRole.student, UniFlowRole.delegate};
const Set<UniFlowRole> _courseRoles = universityRoles;

/// Routes et onglets limités aux collections et parcours du contrat Firebase campus.
const List<NavDestination> navDestinations = [
  NavDestination(path: '/accueil', label: 'Accueil', icon: UniIcons.dashboard, roles: everyRole, barRoles: everyRole),
  NavDestination(path: '/ues', label: 'Cours', icon: UniIcons.courses, roles: _courseRoles, barRoles: _courseRoles),
  NavDestination(path: '/emploi-du-temps', label: 'Emploi du temps', icon: UniIcons.schedule, roles: _courseRoles),
  NavDestination(
      path: '/inscriptions', label: 'Inscriptions', icon: UniIcons.directory, roles: {..._learners, UniFlowRole.admin}),
  NavDestination(
      path: '/presence',
      label: 'Présences',
      icon: UniIcons.attendance,
      roles: {..._learners, UniFlowRole.teacher, UniFlowRole.admin}),
  NavDestination(path: '/notes', label: 'Notes', icon: UniIcons.grades, roles: _courseRoles, barRoles: _learners),
  NavDestination(path: '/devoirs', label: 'Devoirs', icon: UniIcons.assignments, roles: _courseRoles),
  NavDestination(path: '/bibliotheque', label: 'Bibliothèque', icon: UniIcons.library, roles: everyRole),
  NavDestination(path: '/notifications', label: 'Notifications', icon: UniIcons.notifications, roles: everyRole),
  NavDestination(
      path: '/frais',
      label: 'Frais de scolarité',
      icon: UniIcons.accounts,
      roles: {UniFlowRole.student, UniFlowRole.admin}),
  NavDestination(path: '/bourses', label: 'Bourses', icon: UniIcons.grades, roles: everyRole),
  NavDestination(path: '/validations', label: 'Validations', icon: UniIcons.coordination, roles: {UniFlowRole.admin}, barRoles: {UniFlowRole.admin}),
  NavDestination(path: '/annuaire', label: 'Comptes & rôles', icon: UniIcons.directory, roles: {UniFlowRole.admin}),
  NavDestination(path: '/depots', label: 'Dépôts & rendus', icon: UniIcons.assignments, roles: {UniFlowRole.delegate, UniFlowRole.teacher, UniFlowRole.admin}),
  NavDestination(path: '/salles', label: 'Salles de cours', icon: UniIcons.courses, roles: everyRole),
];

List<NavDestination> destinationsFor(UniFlowRole role) => navDestinations.where((d) => d.allows(role)).toList();
List<NavDestination> bottomBarFor(UniFlowRole role) => destinationsFor(role).where((d) => d.inBarFor(role)).toList();
List<NavDestination> overflowFor(UniFlowRole role) => destinationsFor(role).where((d) => !d.inBarFor(role)).toList();
const int maxBottomTabs = 4;
List<NavDestination> primaryTabsFor(UniFlowRole role) => bottomBarFor(role).take(maxBottomTabs).toList();
List<NavDestination> menuEntriesFor(UniFlowRole role) => overflowFor(role);
bool canAccessPath(UniFlowRole role, String location) {
  NavDestination? match;
  for (final d in navDestinations) {
    if ((location == d.path || location.startsWith('${d.path}/')) &&
        (match == null || d.path.length > match.path.length)) match = d;
  }
  return match == null || match.allows(role);
}

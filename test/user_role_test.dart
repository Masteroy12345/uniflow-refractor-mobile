import 'package:flutter_test/flutter_test.dart';
import 'package:uniflow_mobile/models/user_role.dart';

void main() {
  test('les rôles campus sont normalisés et les rôles inconnus retombent sur étudiant', () {
    expect(mapRole('student'), UniFlowRole.student);
    expect(mapRole('delegate'), UniFlowRole.delegate);
    expect(mapRole('teacher'), UniFlowRole.teacher);
    expect(mapRole('admin'), UniFlowRole.admin);
    expect(mapRole('ADMIN'), UniFlowRole.admin);
    expect(mapRole('superadmin'), UniFlowRole.student);
    expect(mapRole(null), UniFlowRole.student);
  });
  test('aucune destination personnelle, abonnement ou gamification n’est déclarée', () {
    final active = navDestinations.map((d) => d.path).toSet();
    expect(
        active.intersection(
            {'/espace-personnel', '/abonnement', '/badges', '/quetes', '/matieres', '/taches', '/agenda'}),
        isEmpty);
  });
  test('les destinations et onglets autorisés restent cohérents par rôle campus', () {
    for (final destination in navDestinations) {
      expect(destination.roles, isNotEmpty);
      expect(destination.barRoles.difference(destination.roles), isEmpty);
    }
    for (final role in universityRoles) {
      expect(bottomBarFor(role), isNotEmpty);
      for (final destination in destinationsFor(role)) {
        expect(canAccessPath(role, destination.path), isTrue);
      }
    }
    expect(canAccessPath(UniFlowRole.student, '/etudiants'), isTrue); // Hors table : le routeur gère la route.
  });
  test('les valeurs métier sont transmises lowercase', () {
    expect(UniFlowRole.values.map((r) => r.wireValue).toSet(), {'student', 'delegate', 'teacher', 'admin'});
  });
}

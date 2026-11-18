import 'package:flutter_test/flutter_test.dart';
import 'package:uniflow_mobile/router/app_router.dart';
import 'package:uniflow_mobile/router/shell_pages.dart';
import 'package:uniflow_mobile/models/user_role.dart';

void main() {
  test('l’inscription reste une route publique distincte', () {
    expect(routePaths, contains('/register'));
    expect(publicPaths, contains('/register'));
  });
  test('seules les destinations campus contractuelles sont actives', () {
    const campus = {
      '/accueil',
      '/ues',
      '/emploi-du-temps',
      '/inscriptions',
      '/presence',
      '/notes',
      '/devoirs',
      '/bibliotheque',
      '/notifications',
      '/frais',
      '/bourses'
    };
    expect(shellPages.map((page) => page.path).toSet(), containsAll(campus));
    expect(routePaths, isNot(contains('/abonnement')));
    expect(routePaths, isNot(contains('/espace-personnel')));
    expect(routePaths, isNot(contains('/badges')));
    expect(routePaths, isNot(contains('/quetes')));
    expect(navDestinations.map((entry) => entry.path), containsAll(campus));
  });
}

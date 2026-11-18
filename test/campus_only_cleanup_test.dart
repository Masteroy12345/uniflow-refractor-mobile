import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:uniflow_mobile/router/app_router.dart';

void main() {
  group('Contrat campus-only', () {
    test('les parcours de gamification et abonnement restent inactifs', () {
      expect(inactiveCampusPaths, containsAll(['/badges', '/quetes', '/abonnement']));
      expect(routePaths, isNot(contains('/badges')));
      expect(routePaths, isNot(contains('/quetes')));
      expect(routePaths, isNot(contains('/abonnement')));
    });

    test('aucun widget Android de série ou de démo n’est enregistré', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final activity = File('android/app/src/main/kotlin/com/uniflow/kernelforge/MainActivity.kt').readAsStringSync();
      expect(manifest, isNot(contains('UniStreakWidgetProvider')));
      expect(manifest, isNot(contains('android.appwidget.action.APPWIDGET_UPDATE')));
      expect(activity, isNot(contains('UniStreakWidgetProvider')));
      expect(activity, isNot(contains('MethodChannel')));
      final strings = File('android/app/src/main/res/values/strings.xml').readAsStringSync();
      expect(strings, isNot(contains('widget_streak_description')));
      expect(File('lib/widgets/uni_reminder_widget.dart').existsSync(), isFalse);
    });

    test('le service garde les alertes urgentes réelles sans générateur de rappel fictif', () {
      final service = File('lib/services/notification_service.dart').readAsStringSync();
      expect(service, contains('showUrgent'));
      expect(service, isNot(contains('triggerTestReminder')));
      expect(service, isNot(contains('showReminder')));
      expect(service, isNot(contains('14 jours')));
      expect(service, isNot(contains('INF4067')));
    });
  });
}

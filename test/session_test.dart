// Déconnexion et suppression de compte.
//
// Chaque bouton « Se déconnecter » remettait sa propre liste de providers à
// zéro ; la suppression autonome est maintenant refusée par le contrat campus
// et renvoyée vers l'administration. Ces tests exercent `SessionController`
// avec des dépendances Firebase simulées, puis les écrans qui l'appellent.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow_mobile/models/appwrite_models.dart';
import 'package:uniflow_mobile/offline/local_database.dart';
import 'package:uniflow_mobile/offline/offline_providers.dart';
import 'package:uniflow_mobile/offline/outbox.dart';
import 'package:uniflow_mobile/offline/session_store.dart';
import 'package:uniflow_mobile/offline/sync_engine.dart';
import 'package:uniflow_mobile/providers/providers.dart';
import 'package:uniflow_mobile/providers/session_controller.dart';
import 'package:uniflow_mobile/repositories/auth_repository.dart';
import 'package:uniflow_mobile/screens/delete_account.dart';
import 'package:uniflow_mobile/screens/settings.dart';

import 'layout_test_support.dart';

class _Gateway implements SessionGateway {
  static const goodPassword = 'secret';
  int cookiesCleared = 0;

  @override
  Future<void> openSession(String email, String password) async {
    if (password != goodPassword) throw AuthException('Adresse ou mot de passe incorrect.');
  }

  @override
  Future<Map<String, dynamic>> callService(String path, Map<String, dynamic> body) async {
    throw UnsupportedError('Les services Appwrite ne sont pas utilisés par le parcours campus Firebase.');
  }

  @override
  Future<void> clearCookies() async => cookiesCleared++;
}

class _Auth implements AuthRepository {
  int logouts = 0;
  int passwordVerifications = 0;
  int deletionAttempts = 0;
  final Object? logoutError;
  final Object? passwordError;
  _Auth({this.logoutError, this.passwordError});

  @override
  Future<void> logout() async {
    logouts++;
    if (logoutError != null) throw logoutError!;
  }

  @override
  Future<UniFlowUser?> getCurrentUser() async => user();
  @override
  Future<UniFlowUser?> getCurrentUserStrict() async => user();
  @override
  Future<UniFlowUser?> refreshProfile() async => user();
  @override
  Future<void> login(String email, String password, {UniFlowAccountType? accountTypeHint}) async {}
  @override
  Future<UniFlowUser> register(RegistrationInput input) async => user();
  @override
  Future<bool> provisionAcademicRegistration({String matricule = ''}) async => true;
  @override
  Future<void> retryAcademicProvisioning(UniFlowUser user) async {}
  @override
  bool get academicProvisioningPending => false;
  @override
  Future<void> sendPasswordRecovery(String email) async {}
  @override
  Future<void> loginWithGoogle() async {}
  @override
  Future<UniFlowUser> updateUsername(String userId, String username) async => user();
  @override
  Future<void> verifyPassword(String email, String password) async {
    passwordVerifications++;
    if (passwordError != null) throw passwordError!;
    if (password != _Gateway.goodPassword) throw AuthException('Mot de passe incorrect.');
  }

  @override
  Future<void> deleteOwnAccount() async {
    deletionAttempts++;
    throw AuthException('La suppression du profil doit être traitée par l’administration campus.');
  }
}

/// Un `SessionController` sur un vrai `ProviderContainer`, pour vérifier
/// l'effet réel sur les providers plutôt qu'un appel simulé.
({ProviderContainer container, _Gateway gateway, _Auth auth}) _rig({
  _Gateway? gateway,
  _Auth? auth,
  UniFlowUser? Function()? currentUser,
}) {
  final g = gateway ?? _Gateway();
  final a = auth ?? _Auth();
  final container = ProviderContainer(overrides: [
    authRepositoryProvider.overrideWithValue(a),
    currentUserProvider.overrideWith((ref) => currentUser?.call() ?? user()),
    authStatusProvider.overrideWith((ref) => AuthStatus.signedIn),
    studentsProvider.overrideWith((ref) => const [student]),
    teachersProvider.overrideWith((ref) => const [teacher]),
    uesProvider.overrideWith((ref) => const [ue]),
    academicSyncProvider.overrideWith((ref) async {}),
    scopedCoursesProvider.overrideWith((ref) => Stream.value(const [])),
    scopedSchedulesProvider.overrideWith((ref) => Stream.value(const [])),
    // Base locale et stockage chiffré en mémoire : la déconnexion volontaire
    // oublie les données du compte, ce qu'on vérifie ici sans greffon natif.
    localDatabaseProvider.overrideWith((ref) {
      final db = LocalDatabase.memory();
      ref.onDispose(db.close);
      return db;
    }),
    sessionStoreProvider.overrideWithValue(SessionStore(InMemoryKeyValueStore())),
    syncStateProvider.overrideWith((ref) => Stream.value(const SyncState())),
    sessionControllerProvider.overrideWith(
      (ref) => SessionController(ref, g, a, localDirectories: () async => const []),
    ),
  ]);
  return (container: container, gateway: g, auth: a);
}

void main() {
  group('SessionController.signOut', () {
    test('ferme la session serveur, vide cookies et providers, bascule sur signedOut', () async {
      final r = _rig();
      addTearDown(r.container.dispose);
      expect(r.container.read(currentUserProvider), isNotNull);

      await r.container.read(sessionControllerProvider).signOut();

      expect(r.auth.logouts, 1);
      expect(r.gateway.cookiesCleared, 1);
      expect(r.container.read(currentUserProvider), isNull);
      expect(r.container.read(studentsProvider), isEmpty);
      expect(r.container.read(teachersProvider), isEmpty);
      expect(r.container.read(uesProvider), isEmpty);
      expect(r.container.read(authStatusProvider), AuthStatus.signedOut);
    });

    test('départ volontaire : cache et outbox du compte oubliés ; expiration : conservés', () async {
      final r = _rig();
      addTearDown(r.container.dispose);
      final db = r.container.read(localDatabaseProvider);
      final owner = r.container.read(currentUserProvider)!.id;
      final outbox = Outbox(db);
      await db.upsertDocuments('academic_courses', owner, [const CachedDocument(id: 'c1', data: {})]);
      await outbox.enqueue(owner: owner, kind: OutboxKind.service, payload: {'path': '/x'});

      // Session expirée : on redemande le mot de passe, rien n'est perdu.
      await r.container.read(sessionControllerProvider).signOut(deleteRemoteSession: false, keepLocalData: true);
      expect(r.container.read(authStatusProvider), AuthStatus.signedOut);
      expect(await db.countDocuments('academic_courses', owner: owner), 1);
      expect(await outbox.pendingCount(owner), 1);

      // Départ volontaire : l'appareil oublie le compte.
      r.container.read(currentUserProvider.notifier).state = user();
      await r.container.read(sessionControllerProvider).signOut();
      expect(await db.countDocuments('academic_courses', owner: owner), 0);
      expect(await outbox.pendingCount(owner), 0);
    });

    test('une session déjà expirée côté serveur ne bloque pas la sortie', () async {
      final r = _rig(auth: _Auth(logoutError: AuthException('Session expirée')));
      addTearDown(r.container.dispose);

      await r.container.read(sessionControllerProvider).signOut();

      expect(r.container.read(authStatusProvider), AuthStatus.signedOut);
      expect(r.container.read(currentUserProvider), isNull);
    });
  });

  group('SessionController.deleteOwnAccount', () {
    test('refuse la suppression autonome et conserve la session pour le traitement administratif', () async {
      final r = _rig();
      addTearDown(r.container.dispose);

      await expectLater(
        r.container.read(sessionControllerProvider).deleteOwnAccount(),
        throwsA(isA<AccountDeletionException>().having(
          (e) => e.message,
          'message',
          contains('traitée par l’administration campus'),
        )),
      );
      expect(r.auth.deletionAttempts, 1);
      expect(r.auth.logouts, 0);
      expect(r.gateway.cookiesCleared, 0);
      expect(r.container.read(authStatusProvider), AuthStatus.signedIn);
      expect(r.container.read(currentUserProvider), isNotNull);
    });

    test('vérifie le mot de passe avec le repository et traduit une erreur Firebase', () async {
      final r = _rig(auth: _Auth(passwordError: AuthException('Reconnectez-vous pour continuer.')));
      addTearDown(r.container.dispose);

      await expectLater(
        r.container.read(sessionControllerProvider).verifyPassword('ravel@uniflow.edu', 'secret'),
        throwsA(isA<AccountDeletionException>().having((e) => e.message, 'message', contains('Reconnectez-vous'))),
      );
      expect(r.auth.passwordVerifications, 1);
      expect(r.container.read(authStatusProvider), AuthStatus.signedIn);
      expect(r.container.read(currentUserProvider), isNotNull);
    });
  });

  group('describeDeletionFailure', () {
    test('conserve et traduit les messages Firebase connus', () {
      expect(describeDeletionFailure(message: 'requires-recent-login'), contains('Reconnectez-vous'));
      expect(describeDeletionFailure(message: 'SocketException: Failed host lookup'), contains('injoignable'));
      expect(describeDeletionFailure(message: 'Texte serveur'), 'Texte serveur');
      expect(describeDeletionFailure(), 'La suppression du compte a échoué.');
    });

    test('isSessionExpired reconnaît une session non authentifiée', () {
      expect(isSessionExpired(Exception('Unauthenticated')), isTrue);
      expect(isSessionExpired(Exception('autre erreur')), isFalse);
      expect(isSessionExpired(null), isFalse);
    });

    test('deletionKeywordMatches exige le mot exact', () {
      expect(deletionKeywordMatches('SUPPRIMER'), isTrue);
      expect(deletionKeywordMatches('  SUPPRIMER '), isTrue);
      expect(deletionKeywordMatches('supprimer'), isFalse);
      expect(deletionKeywordMatches(''), isFalse);
    });
  });

  group('écran Réglages : Se déconnecter', () {
    testWidgets('confirme, puis passe par le contrôleur de session', (tester) async {
      final r = _rig();
      addTearDown(r.container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: r.container,
        child: const MaterialApp(home: SettingsScreen()),
      ));
      await tester.pumpAndSettle();

      // La section « Hors ligne » a allongé la page : le bouton est sous le
      // pli en 800×600, `scrollUntilVisible` ne garantit pas qu'il soit
      // réellement à l'écran, `ensureVisible` oui.
      await tester.scrollUntilVisible(find.text('Se déconnecter'), 200);
      await tester.ensureVisible(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      expect(find.text('Se déconnecter ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Se déconnecter'));
      await tester.pumpAndSettle();

      expect(r.auth.logouts, 1);
      expect(r.container.read(authStatusProvider), AuthStatus.signedOut);
      expect(tester.takeException(), isNull);
    });
  });

  group('écran Supprimer mon compte', () {
    Future<void> pumpScreen(WidgetTester tester, ProviderContainer container) async {
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: DeleteAccountScreen()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('mauvais mot de passe : erreur, on reste à l\'étape 1', (tester) async {
      final r = _rig();
      addTearDown(r.container.dispose);
      await pumpScreen(tester, r.container);

      await tester.enterText(find.byType(TextField), 'faux');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(find.text('Supprimer définitivement mon compte'), findsNothing);
      expect(r.auth.passwordVerifications, 1);
    });

    testWidgets('bon mot de passe puis SUPPRIMER : refus expliqué, session conservée', (tester) async {
      final r = _rig();
      addTearDown(r.container.dispose);
      await pumpScreen(tester, r.container);

      await tester.enterText(find.byType(TextField), 'secret');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer définitivement mon compte'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'supprimer');
      await tester.tap(find.text('Supprimer définitivement mon compte'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Recopiez exactement'), findsOneWidget);
      expect(r.auth.deletionAttempts, 0);

      await tester.enterText(find.byType(TextField), 'SUPPRIMER');
      await tester.tap(find.text('Supprimer définitivement mon compte'));
      await tester.pumpAndSettle();

      expect(find.textContaining('traitée par l’administration campus'), findsOneWidget);
      expect(r.auth.deletionAttempts, 1);
      expect(r.container.read(authStatusProvider), AuthStatus.signedIn);
      expect(tester.takeException(), isNull);
    });

    testWidgets('un superadmin n\'a pas le formulaire', (tester) async {
      final r = _rig(
        currentUser: () => UniFlowUser(
          id: 'k',
          email: 'kernel@forge.codes',
          name: 'Kernel',
          accountType: 'university',
          role: 'superadmin',
        ),
      );
      addTearDown(r.container.dispose);
      await pumpScreen(tester, r.container);

      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('ne peut pas être supprimé'), findsOneWidget);
    });
  });
}

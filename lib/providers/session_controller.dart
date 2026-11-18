import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../offline/offline_providers.dart';
import '../repositories/auth_repository.dart';
import 'providers.dart';

class SessionController {
  SessionController(this._ref, this._gateway, this._auth, {Future<List<Directory>> Function()? localDirectories})
      : _localDirectories = localDirectories ?? _defaultLocalDirectories;
  final Ref _ref;
  final SessionGateway _gateway;
  final AuthRepository _auth;
  final Future<List<Directory>> Function() _localDirectories;

  static Future<List<Directory>> _defaultLocalDirectories() async {
    final docs = await getApplicationDocumentsDirectory();
    return [Directory('${docs.path}/uniflow_cache')];
  }

  Future<void> signOut({bool deleteRemoteSession = true, bool keepLocalData = false}) async {
    if (deleteRemoteSession) {
      try {
        await _auth.logout();
      } catch (_) {}
    }
    await clearLocalState(keepLocalData: keepLocalData);
  }

  Future<void> clearLocalState({bool keepLocalData = false}) async {
    final uid = _ref.read(currentUserProvider)?.id;
    try {
      await _ref.read(sessionStoreProvider).clear();
    } catch (_) {}
    if (!keepLocalData && uid != null && uid.isNotEmpty) {
      try {
        await _ref.read(localDatabaseProvider).forgetOwner(uid);
      } catch (_) {}
    }
    try {
      await _gateway.clearCookies();
    } catch (_) {}
    try {
      for (final dir in await _localDirectories()) {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      }
    } catch (_) {}
    _ref.read(currentUserProvider.notifier).state = null;
    _ref.read(studentsProvider.notifier).state = const [];
    _ref.read(teachersProvider.notifier).state = const [];
    _ref.read(uesProvider.notifier).state = const [];
    _ref.read(enrollmentsProvider.notifier).state = const [];
    _ref.read(scopeSelectionProvider.notifier).state = null;
    _ref.invalidate(scopedCoursesProvider);
    _ref.invalidate(scopedSchedulesProvider);
    _ref.read(authStatusProvider.notifier).state = AuthStatus.signedOut;
  }

  Future<void> verifyPassword(String email, String password) async {
    try {
      await _auth.verifyPassword(email, password);
    } on AuthException catch (e) {
      throw AccountDeletionException(e.message);
    }
  }

  Future<void> deleteOwnAccount() async {
    try {
      await _auth.deleteOwnAccount();
      await clearLocalState();
    } on AuthException catch (e) {
      throw AccountDeletionException(describeDeletionFailure(message: e.message));
    } on fb.FirebaseAuthException catch (e) {
      throw AccountDeletionException(describeDeletionFailure(message: e.message, code: e.code));
    } catch (e) {
      throw AccountDeletionException(describeDeletionFailure(message: e.toString()));
    }
  }
}

bool isSessionExpired(Object? error) {
  if (error is fb.FirebaseAuthException)
    return error.code == 'user-token-expired' || error.code == 'requires-recent-login';
  final text = error?.toString().toLowerCase() ?? '';
  return text.contains('user-token-expired') || text.contains('unauthenticated');
}

String describeDeletionFailure({Object? code, String? message}) {
  final text = (message ?? '').trim();
  if (text.contains('administre la plateforme') || text.contains('SUPERADMIN_PROTECTED'))
    return 'Ce compte ne peut pas être supprimé : il administre la plateforme.';
  if (text.contains('requires-recent-login')) return 'Reconnectez-vous puis réessayez la suppression du compte.';
  if (text.contains('SocketException') || text.contains('Failed host lookup'))
    return 'Firebase est injoignable depuis cet appareil.';
  if (text.isEmpty) return 'La suppression du compte a échoué.';
  return text;
}

class AccountDeletionException implements Exception {
  final String message;
  const AccountDeletionException(this.message);
  @override
  String toString() => message;
}

abstract class SessionGateway {
  Future<void> openSession(String email, String password);
  Future<Map<String, dynamic>> callService(String path, Map<String, dynamic> body);
  Future<void> clearCookies();
}

class FirebaseSessionGateway implements SessionGateway {
  @override
  Future<void> openSession(String email, String password) async {
    await fb.FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<Map<String, dynamic>> callService(String path, Map<String, dynamic> body) async =>
      throw UnsupportedError('Les services Appwrite ne sont pas utilisés par le parcours campus Firebase.');
  @override
  Future<void> clearCookies() async {}
}

final sessionControllerProvider = Provider<SessionController>(
    (ref) => SessionController(ref, FirebaseSessionGateway(), ref.watch(authRepositoryProvider)));

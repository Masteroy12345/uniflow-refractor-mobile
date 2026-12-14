import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_campus_repository.dart';
import '../models/appwrite_models.dart';

/// L'application ne propose qu'une inscription campus, publique et étudiante.
enum UniFlowAccountType { university }

final RegExp academicLevelPattern = RegExp(r'^[A-Z]\d$');
const String webRegisterUrl = 'https://uniflow.kernelforge.codes/register';
const String passwordResetUrl = 'https://uniflow.kernelforge.codes/reset-password';

class RegistrationInput {
  final String email;
  final String password;
  final String name;
  final UniFlowAccountType accountType;
  final String university;
  final String faculty;
  final String program;
  final String? level;
  final String matricule;
  final String phone;
  final List<String> availableLevels;
  final Object? role; // Ignoré intentionnellement : l'inscription publique ne peut pas choisir un rôle.
  const RegistrationInput({
    required this.email,
    required this.password,
    required this.name,
    this.accountType = UniFlowAccountType.university,
    this.university = '',
    this.faculty = '',
    this.program = '',
    this.level,
    this.matricule = '',
    this.phone = '',
    this.availableLevels = const [],
    this.role,
  });
}

Map<String, dynamic> registrationProfileDocument(RegistrationInput input,
    {required String uid, required String email, required String name}) {
  final normalizedName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  final parts = normalizedName.split(' ');
  return {
    'uid': uid,
    'email': email.trim().toLowerCase(),
    'displayName': normalizedName,
    'firstName': parts.first,
    'lastName': parts.length > 1 ? parts.skip(1).join(' ') : '',
    'phone': input.phone.trim(),
    'universityId': input.university.trim(),
    'facultyId': input.faculty.trim(),
    'programId': input.program.trim(),
    'level': (input.level ?? '').trim().toUpperCase(),
    'studentNumber': input.matricule.trim(),
    'role': 'student',
    'status': 'active',
    'photoUrl': null,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

String? passwordConfirmationError(String password, String confirmation) {
  if (confirmation.isEmpty) return 'Confirmez votre mot de passe.';
  if (password != confirmation) return 'Les deux mots de passe ne correspondent pas.';
  return null;
}

String? validateRegistration(RegistrationInput input) {
  if (input.name.trim().length < 2) return 'Indiquez votre nom complet.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input.email.trim())) return 'Adresse e-mail invalide.';
  if (input.password.length < 8) return 'Le mot de passe doit faire au moins 8 caractères.';
  if (input.university.trim().isEmpty) return 'Indiquez l’identifiant de votre université.';
  if (input.faculty.trim().isEmpty) return 'Indiquez l’identifiant de votre faculté.';
  if (input.program.trim().isEmpty) return 'Indiquez l’identifiant de votre filière.';
  final level = input.level?.trim().toUpperCase() ?? '';
  if (!academicLevelPattern.hasMatch(level)) return 'Choisissez un niveau valide.';
  if (input.availableLevels.isNotEmpty && !input.availableLevels.contains(level))
    return 'Ce niveau n’est pas ouvert dans cette filière.';
  if (input.matricule.trim().isEmpty) return 'Indiquez votre matricule étudiant.';
  return null;
}

class AuthRepository {
  AuthRepository(this._backend);
  final FirebaseCampusRepository _backend;
  fb.FirebaseAuth get _auth => _backend.auth;
  FirebaseFirestore get _db => _backend.db;

  Future<void> login(String email, String password, {UniFlowAccountType? accountTypeHint}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    }
  }

  Future<void> logout() => _auth.signOut();

  fb.User? get currentFirebaseUser => _auth.currentUser;

  /// Authentification directe via Google OAuth (Firebase Auth).
  /// Retourne le profil `UniFlowUser` si `users/{uid}` existe déjà, sinon `null`
  /// pour déclencher l'écran de complétion du profil campus.
  Future<UniFlowUser?> loginWithGoogle() async {
    try {
      final provider = fb.GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
      await _auth.signInWithProvider(provider);
      return await getCurrentUser();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    }
  }

  /// Finalise et active immédiatement le profil étudiant (`status: active`, `role: student`) après une
  /// connexion Google directe lorsque `users/{uid}` n'existe pas encore.
  Future<UniFlowUser> completeGoogleProfile({
    required String name,
    required String university,
    required String faculty,
    required String program,
    required String level,
    required String matricule,
    String phone = '',
  }) async {
    final account = _auth.currentUser;
    if (account == null) {
      throw AuthException('Session Google expirée. Reconnectez-vous avec Google.');
    }
    if (name.trim().length < 2) throw AuthException('Indiquez votre nom complet.');
    if (university.trim().isEmpty) throw AuthException('Indiquez l’identifiant de votre université.');
    if (faculty.trim().isEmpty) throw AuthException('Indiquez l’identifiant de votre faculté.');
    if (program.trim().isEmpty) throw AuthException('Indiquez l’identifiant de votre filière.');
    final normalizedLevel = level.trim().toUpperCase();
    if (!academicLevelPattern.hasMatch(normalizedLevel)) {
      throw AuthException('Indiquez un niveau valide (ex. L1, L2, M1).');
    }
    if (matricule.trim().isEmpty) throw AuthException('Indiquez votre matricule étudiant.');

    final normalizedName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final parts = normalizedName.split(' ');
    try {
      await account.updateDisplayName(normalizedName);
      await _db.collection('users').doc(account.uid).set({
        'uid': account.uid,
        'email': (account.email ?? '').trim().toLowerCase(),
        'displayName': normalizedName,
        'firstName': parts.first,
        'lastName': parts.length > 1 ? parts.skip(1).join(' ') : '',
        'phone': phone.trim(),
        'universityId': university.trim(),
        'facultyId': faculty.trim(),
        'programId': program.trim(),
        'level': normalizedLevel,
        'studentNumber': matricule.trim(),
        'role': 'student',
        'status': 'active',
        'photoUrl': account.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return (await getCurrentUserStrict())!;
    } on FirebaseException catch (e) {
      throw AuthException(
          'Profil campus non enregistré (${e.code}). Vérifiez votre connexion et les règles Firestore.');
    }
  }

  Future<UniFlowUser> register(RegistrationInput input) async {
    final invalid = validateRegistration(input);
    if (invalid != null) throw AuthException(invalid);
    try {
      final credential =
          await _auth.createUserWithEmailAndPassword(email: input.email.trim(), password: input.password);
      final account = credential.user!;
      final normalizedName = input.name.trim().replaceAll(RegExp(r'\s+'), ' ');
      await account.updateDisplayName(normalizedName);
      await _db.collection('users').doc(account.uid).set(registrationProfileDocument(
            input,
            uid: account.uid,
            email: account.email ?? input.email,
            name: normalizedName,
          ));
      return (await getCurrentUserStrict())!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    } on FirebaseException catch (e) {
      throw AuthException(
          'Compte Firebase créé, mais son profil campus n’a pas été enregistré (${e.code}). Contactez l’administration.');
    }
  }

  Future<bool> provisionAcademicRegistration({String matricule = ''}) async => true;
  Future<void> retryAcademicProvisioning(UniFlowUser user) async {}
  bool get academicProvisioningPending => false;

  Future<void> sendPasswordRecovery(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    }
  }

  Future<UniFlowUser?> getCurrentUser() async {
    try {
      return await getCurrentUserStrict();
    } catch (_) {
      return null;
    }
  }

  Future<UniFlowUser?> getCurrentUserStrict() async {
    final account = _auth.currentUser;
    if (account == null) return null;
    final data = await _backend.profile(account.uid);
    if (data == null) return null;
    final role = (data['role'] ?? 'student').toString().trim().toLowerCase();
    final safeRole = const {'student', 'delegate', 'teacher', 'admin'}.contains(role) ? role : 'student';
    final status = (data['status'] ?? 'pending').toString().trim().toLowerCase();
    final displayName = (data['displayName'] ?? account.displayName ?? '').toString();
    return UniFlowUser(
      uid: account.uid,
      email: (data['email'] ?? account.email ?? '').toString(),
      displayName: displayName,
      firstName: (data['firstName'] ?? '').toString(),
      lastName: (data['lastName'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      universityId: (data['universityId'] ?? '').toString(),
      facultyId: (data['facultyId'] ?? '').toString(),
      programId: (data['programId'] ?? '').toString(),
      level: (data['level'] ?? '').toString(),
      studentNumber: (data['studentNumber'] ?? '').toString(),
      role: safeRole,
      status: status,
      photoUrl: data['photoUrl']?.toString(),
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  Future<UniFlowUser?> refreshProfile() => getCurrentUser();

  /// Le contrat client autorise uniquement displayName/firstName/lastName/phone/photoUrl/updatedAt.
  Future<UniFlowUser> updateUsername(String userId, String username) async =>
      throw AuthException('La modification du pseudo n’est pas prise en charge par le profil campus.');

  Future<void> verifyPassword(String email, String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw AuthException('Reconnectez-vous pour continuer.');
    try {
      await user.reauthenticateWithCredential(fb.EmailAuthProvider.credential(email: email, password: password));
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    }
  }

  Future<void> deleteOwnAccount() async =>
      throw AuthException('La suppression du profil doit être traitée par l’administration campus.');
}

String _authMessage(fb.FirebaseAuthException error) => switch (error.code) {
      'email-already-in-use' => 'Un compte existe déjà avec cette adresse.',
      'invalid-email' => 'Adresse e-mail invalide.',
      'weak-password' => 'Choisissez un mot de passe plus robuste.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Adresse ou mot de passe incorrect.',
      'too-many-requests' => 'Trop de tentatives : réessayez plus tard.',
      'network-request-failed' => 'Firebase est injoignable. Vérifiez votre connexion réseau.',
      _ => 'Opération Firebase refusée (${error.code}).',
    };
String loginErrorMessage(Object error) =>
    error is AuthException ? error.message : 'Échec de connexion Firebase : $error';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(firebaseCampusRepositoryProvider)));
String welcomeMessage(UniFlowUser user, {bool pendingCourses = false}) => user.status == 'pending'
    ? 'Votre demande d’inscription est en attente de validation par votre établissement.'
    : 'Bienvenue sur UniFlow${user.firstName.isEmpty ? '' : ', ${user.firstName}'}. Vos informations campus sont synchronisées.';

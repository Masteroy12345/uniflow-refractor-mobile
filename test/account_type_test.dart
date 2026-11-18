import 'package:flutter_test/flutter_test.dart';
import 'package:uniflow_mobile/repositories/auth_repository.dart';

void main() {
  test('le profil public suit exactement users/{uid} et reste student/pending', () {
    const input = RegistrationInput(
        email: 'etudiant@example.edu',
        password: 'motdepasse',
        name: 'Ada Lovelace',
        university: 'univ-1',
        faculty: 'fac-1',
        program: 'prog-1',
        level: 'L2',
        matricule: 'M-12',
        phone: '+237000');
    final profile = registrationProfileDocument(input, uid: 'firebase-uid', email: input.email, name: input.name);
    expect(profile.keys.toSet(), {
      'uid',
      'email',
      'displayName',
      'firstName',
      'lastName',
      'phone',
      'universityId',
      'facultyId',
      'programId',
      'level',
      'studentNumber',
      'role',
      'status',
      'photoUrl',
      'createdAt',
      'updatedAt',
    });
    expect(profile['uid'], 'firebase-uid');
    expect(profile['universityId'], 'univ-1');
    expect(profile['facultyId'], 'fac-1');
    expect(profile['programId'], 'prog-1');
    expect(profile['studentNumber'], 'M-12');
    expect(profile['role'], 'student');
    expect(profile['status'], 'pending');
    expect(profile.containsKey('accountType'), isFalse);
  });
}

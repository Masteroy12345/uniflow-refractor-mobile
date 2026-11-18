import 'package:flutter_test/flutter_test.dart';
import 'package:uniflow_mobile/repositories/auth_repository.dart';

void main() {
  const input = RegistrationInput(
      email: 'etu@test.cm',
      password: 'motdepasse',
      name: 'Étudiant Test',
      university: 'UY1',
      faculty: 'FS',
      program: 'ICT4D',
      level: 'L1',
      matricule: 'ETU-001');
  test('l’inscription publique exige les informations institutionnelles et un mot de passe valide', () {
    expect(validateRegistration(input), isNull);
    expect(
        validateRegistration(const RegistrationInput(
            email: 'etu@test.cm',
            password: 'motdepasse',
            name: 'Étudiant Test',
            university: 'UY1',
            faculty: 'FS',
            program: 'ICT4D',
            matricule: 'ETU-001')),
        contains('niveau'));
    expect(
        validateRegistration(const RegistrationInput(
            email: 'etu@test.cm',
            password: 'motdepasse',
            name: 'Étudiant Test',
            university: 'UY1',
            faculty: '',
            program: 'ICT4D',
            level: 'L1',
            matricule: 'ETU-001')),
        contains('faculté'));
    expect(
        validateRegistration(const RegistrationInput(
            email: 'etu@test.cm',
            password: 'court',
            name: 'Étudiant Test',
            university: 'UY1',
            faculty: 'FS',
            program: 'ICT4D',
            level: 'L1',
            matricule: 'ETU-001')),
        contains('8 caractères'));
  });
  test('la confirmation est vérifiée avant Firebase Auth', () {
    expect(passwordConfirmationError('secret123', 'secret123'), isNull);
    expect(passwordConfirmationError('secret123', 'autre123'), contains('ne correspondent pas'));
  });
  test('les rôles privilégiés ne sont jamais acceptés comme entrée publique', () {
    final profile = registrationProfileDocument(
        const RegistrationInput(
            email: 'e@x.edu',
            password: 'motdepasse',
            name: 'Étudiant',
            university: 'u',
            faculty: 'f',
            program: 'p',
            level: 'L1',
            matricule: 'm',
            role: 'admin'),
        uid: 'uid',
        email: 'e@x.edu',
        name: 'Étudiant');
    expect(profile['role'], 'student');
    expect(profile['status'], 'pending');
  });
}

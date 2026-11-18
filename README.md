# UniFlow Mobile — campus Firebase

Client Flutter mobile en cours de refonte vers Firebase. Cette branche n’est pas une version complète prête pour la production : seuls les parcours explicitement déclarés dans `lib/router/shell_pages.dart` sont exposés, et les modules non raccordés ne doivent pas être remplacés par des données de démonstration.

## Authentification et données

Sur Android, Firebase Authentication gère la session et Cloud Firestore fournit les données campus. Les collections principales sont `users`, `academic_courses`, `academic_schedules`, `academic_enrollments`, `attendance_records`, `academic_grades`, `academic_assignments`, `academic_library`, `notifications`, `tuition_payments` et `scholarships`. Les écrans vides ou les erreurs reflètent l’état réel de Firebase : l’application ne crée pas de comptes, notes, cours ou présences de démonstration.

L’inscription publique crée un profil étudiant en attente (`role: student`, `status: pending`). Les fonctions administratives d’approbation et de gestion complète des cours, horaires, notes, présences, frais et bourses ne sont pas encore implémentées sur le client mobile. La connexion aux données campus nécessite des règles Firestore déployées et un profil actif avec les bons identifiants universitaires.

Les anciennes vues/fonctions historiques qui ne sont pas reliées au routeur campus ne sont pas des services Firebase et ne doivent pas être utilisées comme parcours actifs. La migration des dépendances et modules hérités reste à terminer.

## Configuration Android

Le projet Firebase communiqué est `uniflow-d79e0`; le fichier client fourni vise le package Android `com.uniflow.kernelforge` et se trouve dans `android/app/google-services.json`. Cette configuration cliente n’est pas une clé Admin SDK. Aucun fichier de compte de service, clé privée ou `.env` avec secrets ne doit être ajouté au dépôt.

La configuration native iOS et les clients Web ne sont pas configurés par ce fichier Android. Les règles Firestore à la racine sont des fichiers locaux de travail : elles ne sont pas déployées automatiquement.

## Construire et tester

Prérequis : Flutter stable (Dart 3.3 ou supérieur) et Java 21 pour Android.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Le SDK Flutter/Dart n’était pas disponible dans l’environnement de refonte; l’analyse, les tests Flutter et la génération APK doivent donc encore être exécutés. La CI GitHub vérifie le format/analyse/tests et fabrique des artefacts Android; elle ne publie une Release qu’à la création d’un tag `v*`.

## Structure utile

- `lib/repositories/auth_repository.dart` : authentification et profil campus Firebase.
- `lib/data/firebase_campus_repository.dart` : lectures Firestore campus.
- `lib/router/shell_pages.dart` : liste des routes réellement accessibles.
- `firestore.rules` : règles locales, alignées avec le dépôt Web.
- `docs/` : publication Android et notes techniques.

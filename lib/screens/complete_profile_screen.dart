import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/uy1_catalog.dart';
import '../providers/onboarding_provider.dart';
import '../providers/providers.dart';
import '../repositories/auth_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/feedback.dart';
import '../widgets/phosphor.dart';

/// Écran de complétion du profil universitaire après authentification directe Google.
/// Sélection stricte en cascade (UY1) : aucune saisie libre pour université, faculté, filière et niveau.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _name = TextEditingController();
  final _matricule = TextEditingController();
  final _phone = TextEditingController();

  String _universityId = campusUniversities.first.id;
  String _facultyId = campusUniversities.first.faculties.first.id;
  String _programId = campusUniversities.first.faculties.first.programs.first.id;
  String _level = campusUniversities.first.faculties.first.programs.first.levels.first;

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final fbUser = ref.read(authRepositoryProvider).currentFirebaseUser;
    if (fbUser?.displayName != null && fbUser!.displayName!.trim().isNotEmpty) {
      _name.text = fbUser.displayName!.trim();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _matricule.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Saisissez votre nom complet.');
      return;
    }
    if (_matricule.text.trim().isEmpty) {
      setState(() => _error = 'Saisissez votre matricule étudiant.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepositoryProvider).completeGoogleProfile(
            name: _name.text,
            university: _universityId,
            faculty: _facultyId,
            program: _programId,
            level: _level,
            matricule: _matricule.text,
            phone: _phone.text,
          );
      if (!mounted) return;
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      ref.read(currentUserProvider.notifier).state = user;
      ref.read(authStatusProvider.notifier).state = AuthStatus.signedIn;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Profil campus activé ! Bienvenue sur votre espace UniFlow.'),
      ));
      context.go('/accueil');
    } catch (error) {
      if (mounted) setState(() => _error = loginErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.read(authRepositoryProvider).currentFirebaseUser?.email ?? '';
    final univ = findUniversity(_universityId);
    final fac = findFaculty(_universityId, _facultyId);
    final prog = findProgram(_universityId, _facultyId, _programId);

    return AuthScaffold(
      headline: const AuthHeadline('Finalisez votre ', 'profil', ' campus.'),
      onBack: _busy
          ? null
          : () async {
              await ref.read(authRepositoryProvider).logout();
              if (context.mounted) context.go('/login');
            },
      child: AuthCard(
        children: [
          Center(child: Image.asset('assets/mascot/uni_pointing.webp', height: 76, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(height: 8))),
          const Text(
            'Compte Google vérifié',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Connecté en tant que $email. Sélectionnez votre faculté, filière et niveau à l’UY1.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            FeedbackBanner(kind: FeedbackKind.failure, message: _error!),
          ],
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _name,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Nom complet', border: OutlineInputBorder()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              value: _universityId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Université', border: OutlineInputBorder()),
              items: campusUniversities.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
              onChanged: _busy
                  ? null
                  : (val) {
                      if (val == null) return;
                      final nextU = findUniversity(val);
                      final nextF = nextU.faculties.first;
                      final nextP = nextF.programs.first;
                      setState(() {
                        _universityId = nextU.id;
                        _facultyId = nextF.id;
                        _programId = nextP.id;
                        _level = nextP.levels.first;
                      });
                    },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              value: _facultyId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Faculté / École', border: OutlineInputBorder()),
              items: univ.faculties.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))).toList(),
              onChanged: _busy
                  ? null
                  : (val) {
                      if (val == null) return;
                      final nextF = findFaculty(_universityId, val);
                      final nextP = nextF.programs.first;
                      setState(() {
                        _facultyId = nextF.id;
                        _programId = nextP.id;
                        _level = nextP.levels.first;
                      });
                    },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              value: _programId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Filière / Programme', border: OutlineInputBorder()),
              items: fac.programs.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
              onChanged: _busy
                  ? null
                  : (val) {
                      if (val == null) return;
                      final nextP = findProgram(_universityId, _facultyId, val);
                      setState(() {
                        _programId = nextP.id;
                        _level = nextP.levels.first;
                      });
                    },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              value: _level,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Niveau', border: OutlineInputBorder()),
              items: prog.levels.map((lv) => DropdownMenuItem(value: lv, child: Text(lv))).toList(),
              onChanged: _busy ? null : (val) => setState(() => _level = val ?? _level),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _matricule,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Matricule étudiant',
                hintText: 'Ex. 23V2011',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _phone,
              enabled: !_busy,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone (optionnel)',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Enregistrer mon profil campus',
            icon: PhosphorIconsBold.graduationCap,
            isLoading: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

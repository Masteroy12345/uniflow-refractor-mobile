import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/uy1_catalog.dart';
import '../providers/onboarding_provider.dart';
import '../providers/providers.dart';
import '../repositories/auth_repository.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/feedback.dart';
import '../widgets/phosphor.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _matricule = TextEditingController();

  String _universityId = campusUniversities.first.id;
  String _facultyId = campusUniversities.first.faculties.first.id;
  String _programId = campusUniversities.first.faculties.first.programs.first.id;
  String _level = campusUniversities.first.faculties.first.programs.first.levels.first;

  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _matricule]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final input = RegistrationInput(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      accountType: UniFlowAccountType.university,
      university: _universityId,
      faculty: _facultyId,
      program: _programId,
      level: _level,
      matricule: _matricule.text,
      role: null,
    );
    final invalid = validateRegistration(input) ?? passwordConfirmationError(_password.text, _confirm.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepositoryProvider).register(input);
      if (!mounted) return;
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      ref.read(currentUserProvider.notifier).state = user;
      ref.read(authStatusProvider.notifier).state = AuthStatus.signedIn;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Compte étudiant créé et activé ! Bienvenue sur votre espace UniFlow.')));
      context.go('/accueil');
    } catch (error) {
      if (mounted) setState(() => _error = loginErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signUpWithGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepositoryProvider).loginWithGoogle();
      if (!mounted) return;
      if (user == null) {
        setState(() => _busy = false);
        context.go('/completer-profil');
        return;
      }
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      ref.read(currentUserProvider.notifier).state = user;
      ref.read(authStatusProvider.notifier).state = AuthStatus.signedIn;
      context.go('/accueil');
    } catch (error) {
      if (mounted) setState(() => _error = loginErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {TextInputType? keyboard, bool password = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            controller: c,
            enabled: !_busy,
            keyboardType: keyboard,
            textInputAction: TextInputAction.next,
            autocorrect: keyboard == TextInputType.emailAddress ? false : true,
            obscureText: password && _obscure,
            textCapitalization:
                keyboard == TextInputType.emailAddress ? TextCapitalization.none : TextCapitalization.words,
            decoration: InputDecoration(
                labelText: label,
                border: const OutlineInputBorder(),
                suffixIcon: password
                    ? IconButton(
                        onPressed: _busy ? null : () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? PhosphorIconsDuotone.eye : PhosphorIconsDuotone.eyeSlash))
                    : null)),
      );

  @override
  Widget build(BuildContext context) {
    final univ = findUniversity(_universityId);
    final fac = findFaculty(_universityId, _facultyId);
    final prog = findProgram(_universityId, _facultyId, _programId);

    return AuthScaffold(
      headline: const AuthHeadline('Inscription au ', 'campus', ' UniFlow'),
      onBack: _busy ? null : () => context.go('/login'),
      child: AuthCard(children: [
        Center(child: Image.asset('assets/mascots/archlord_explain.webp', height: 78, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(height: 8))),
        const Text('Créer un compte étudiant', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text('Université de Yaoundé I · Choisissez votre faculté, votre filière et votre niveau dans les listes.'),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _signUpWithGoogle,
            icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
            label: const Text(
              'S’inscrire directement avec Google',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Avec Google, vous vous connectez d’abord puis sélectionnez votre faculté et filière à l’étape suivante.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 12),
        _field(_name, 'Nom complet'),
        _field(_email, 'Adresse e-mail', keyboard: TextInputType.emailAddress),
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
        _field(_matricule, 'Matricule étudiant'),
        _field(_password, 'Mot de passe (8 caractères minimum)', password: true),
        _field(_confirm, 'Confirmer le mot de passe', password: true),
        if (_error != null) ...[
          FeedbackBanner(kind: FeedbackKind.failure, message: _error!),
          const SizedBox(height: 12)
        ],
        GradientButton(
            label: 'Créer mon compte étudiant',
            icon: PhosphorIconsBold.graduationCap,
            isLoading: _busy,
            onPressed: _busy ? null : _submit),
        const SizedBox(height: 12),
        TextButton(
            onPressed: _busy ? null : () => context.go('/login'), child: const Text('Déjà un compte ? Se connecter')),
      ]),
    );
  }
}

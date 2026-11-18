import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
  final _university = TextEditingController();
  final _faculty = TextEditingController();
  final _program = TextEditingController();
  final _level = TextEditingController();
  final _matricule = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _university, _faculty, _program, _level, _matricule]) {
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
      university: _university.text,
      faculty: _faculty.text,
      program: _program.text,
      level: _level.text,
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
          content:
              Text('Demande envoyée. Votre établissement doit valider le profil étudiant avant l’accès au campus.')));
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
            obscureText: password && _obscure,
            textCapitalization:
                keyboard == TextInputType.emailAddress ? TextCapitalization.none : TextCapitalization.words,
            decoration: InputDecoration(
                labelText: label,
                border: const OutlineInputBorder(),
                suffixIcon: password
                    ? IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? PhosphorIconsDuotone.eye : PhosphorIconsDuotone.eyeSlash))
                    : null)),
      );

  @override
  Widget build(BuildContext context) => AuthScaffold(
        headline: const AuthHeadline('Inscription au ', 'campus', ' UniFlow'),
        onBack: _busy ? null : () => context.go('/login'),
        child: AuthCard(children: [
          const Text('Créer un compte étudiant', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
              'Les comptes délégué, enseignant et administrateur sont attribués par une autorité de l’établissement.'),
          const SizedBox(height: 16),
          _field(_name, 'Nom complet'),
          _field(_email, 'Adresse e-mail', keyboard: TextInputType.emailAddress),
          _field(_university, 'Université / établissement'),
          _field(_faculty, 'Faculté'),
          _field(_program, 'Filière (code officiel)'),
          _field(_level, 'Niveau (ex. L1)'),
          _field(_matricule, 'Matricule étudiant'),
          _field(_password, 'Mot de passe (8 caractères minimum)', password: true),
          _field(_confirm, 'Confirmer le mot de passe', password: true),
          if (_error != null) ...[
            FeedbackBanner(kind: FeedbackKind.failure, message: _error!),
            const SizedBox(height: 12)
          ],
          GradientButton(
              label: 'Envoyer ma demande d’inscription',
              icon: PhosphorIconsBold.graduationCap,
              isLoading: _busy,
              onPressed: _busy ? null : _submit),
          const SizedBox(height: 12),
          TextButton(
              onPressed: _busy ? null : () => context.go('/login'), child: const Text('Déjà un compte ? Se connecter')),
        ]),
      );
}

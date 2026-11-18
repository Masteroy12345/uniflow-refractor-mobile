import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/onboarding_provider.dart';
import '../providers/providers.dart';
import '../repositories/auth_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/phosphor.dart';
import '../widgets/feedback.dart';

/// Écran de connexion campus via le dépôt d'authentification central existant.
///
/// Connexion centrale aux comptes du campus (étudiants, délégués, enseignants
/// et administration). L'authentification reste fournie par le dépôt existant.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Traduit les erreurs du dépôt Firebase en message compréhensible.
  String _readable(Object error) {
    if (error is AuthException) return error.message;
    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('Connection refused') ||
        text.contains('HandshakeException')) {
      return 'Firebase est injoignable depuis cet appareil. Vérifiez la connexion réseau.';
    }
    return text;
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Renseignez votre identifiant et votre mot de passe.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final auth = ref.read(authRepositoryProvider);
      await auth.login(email, password);
      final user = await auth.getCurrentUser();
      if (user == null) {
        throw AuthException(
          'Session créée, mais aucun profil UniFlow n\'est associé à ce compte. '
          'Contactez le support ou l\'administration.',
        );
      }
      if (!mounted) return;
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      ref.read(currentUserProvider.notifier).state = user;
      ref.read(authStatusProvider.notifier).state = AuthStatus.signedIn;
      unawaited(auth.retryAcademicProvisioning(user));
      if (mounted) {
        setState(() => _busy = false);
        final destination = '/accueil';
        context.go(destination);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _readable(e);
      });
      return;
    }

    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      headline: const AuthHeadline('Bienvenue.\nConnectez-vous pour rester ', 'au fil', ' de vos cours.'),
      child: AuthCard(
        children: [
          AuthSheetTitle(
            title: 'Connexion',
            prompt: 'Pas encore de compte ?',
            actionLabel: 'S\'inscrire',
            onAction: _busy ? null : () => context.push('/register'),
          ),
          const SizedBox(height: 14),

          const SizedBox(height: 10),

          if (_error != null) ...[
            const SizedBox(height: 14),
            FeedbackBanner(kind: FeedbackKind.failure, message: _error!),
          ],
          const SizedBox(height: 16),

          // ── Champ Identifiant / Email ──
          TextField(
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Adresse e-mail universitaire ou matricule',
              hintText: 'ict@universite.cm ou 21T2345',
              prefixIcon: const PhosphorIcon(PhosphorIconsBold.identificationBadge, size: 20),
            ),
          ),
          const SizedBox(height: 14),

          // ── Champ Mot de passe ──
          TextField(
            controller: _password,
            enabled: !_busy,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              hintText: '••••••••',
              prefixIcon: const PhosphorIcon(PhosphorIconsBold.lock, size: 20),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                tooltip: _obscure ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                icon: PhosphorIcon(_obscure ? PhosphorIconsBold.eye : PhosphorIconsBold.eyeSlash, size: 20),
              ),
            ),
          ),
          const SizedBox(height: 6),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy ? null : () => context.push('/mot-de-passe-oublie'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Mot de passe oublié ?', style: AppTextStyles.link),
            ),
          ),
          const SizedBox(height: 16),

          // ── Bouton de connexion principal ──
          GradientButton(
            label: 'Se connecter au campus',
            icon: PhosphorIconsBold.buildings,
            isLoading: _busy,
            onPressed: _busy ? null : _submit,
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

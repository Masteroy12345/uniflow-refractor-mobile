import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../widgets/phosphor.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/uni_icons.dart';
import '../widgets/uni/archlord_mascot.dart';
import '../widgets/uni/mascot_dialogue.dart';
import '../widgets/uni/uni_mascot.dart';
import 'onboarding.dart';

/// Ce qu'Archlord et Uni se disent sur l'écran « À propos » — les mêmes
/// répliques que la page « À propos » du web, pour que le fondateur tienne
/// le même discours partout.
const List<DialogueLine> aboutDialogue = [
  DialogueLine.archlord('UniFlow est né dans notre propre faculté : on a commencé par régler nos problèmes '
      'd’emploi du temps.'),
  DialogueLine.uni('Et moi je suis arrivé pour guider les étudiants — même hors ligne, même un mois sans réseau.'),
  DialogueLine.archlord('KERNEL FORGE est une startup : UniFlow est notre premier produit, pas le dernier. On veut '
      'livrer des projets partout dans le monde.'),
  DialogueLine.uni('Chaque chose en son temps : d’abord la rentrée de la Faculté des Sciences !'),
  DialogueLine.archlord('Exactement. Et on construit ça avec vous : vos retours font le produit.'),
];

/// « À propos » : version, qui fabrique UniFlow, liens publics, et le moyen
/// de revoir la présentation du premier lancement.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune application ne peut ouvrir ce lien.')),
      );
    }
  }

  Future<void> _replayOnboarding(BuildContext context) async {
    // On n'efface plus l'état « vu » : il ne vit qu'en mémoire et la
    // présentation revient de toute façon au prochain lancement. Le remettre
    // à `false` ici ferait aussitôt rediriger le routeur vers /bienvenue,
    // par-dessus la page poussée.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const OnboardingScreen(replay: true)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.textMuted;
    return Column(
      children: [
        GradientHeader(
          title: 'À propos',
          subtitle: 'UniFlow · KERNEL FORGE',
          trailing: IconButton(
            tooltip: 'Retour',
            icon: const PhosphorIcon(PhosphorIconsBold.arrowLeft, color: Colors.white),
            onPressed: () => context.canPop() ? context.pop() : context.go('/settings'),
          ),
        ),
        Expanded(
          child: ListView(
            padding: AppInsets.pageList,
            children: [
              const _VersionCard(),
              const SizedBox(height: 14),
              const _KernelForgeCard(),
              const SizedBox(height: 14),
              _AboutCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    _LinkTile(
                      icon: PhosphorIconsDuotone.globe,
                      title: 'Site UniFlow',
                      subtitle: uniflowWebsiteUrl,
                      isDark: isDark,
                      onTap: () => _open(context, uniflowWebsiteUrl),
                    ),
                    const Divider(height: 1),
                    _LinkTile(
                      icon: PhosphorIconsDuotone.code,
                      title: 'Code source sur GitHub',
                      subtitle: 'KERNEL-FORGE-G',
                      isDark: isDark,
                      onTap: () => _open(context, kernelForgeGithubUrl),
                    ),
                    const Divider(height: 1),
                    _LinkTile(
                      icon: PhosphorIconsDuotone.chatsCircle,
                      title: 'Groupe WhatsApp KERNEL FORGE',
                      subtitle: 'Rejoindre la communauté',
                      isDark: isDark,
                      onTap: () => _open(context, kernelForgeWhatsappGroupUrl),
                    ),
                    const Divider(height: 1),
                    _LinkTile(
                      icon: PhosphorIconsDuotone.envelope,
                      title: 'Nous écrire',
                      subtitle: contactEmail,
                      isDark: isDark,
                      onTap: () => _open(context, 'mailto:$contactEmail'),
                    ),
                    const Divider(height: 1),
                    _LinkTile(
                      icon: PhosphorIconsDuotone.usersFour,
                      title: 'L’équipe KERNEL FORGE',
                      subtitle: 'Qui fabrique UniFlow',
                      isDark: isDark,
                      onTap: () => context.push('/equipe'),
                    ),
                    const Divider(height: 1),
                    _LinkTile(
                      key: const ValueKey('about-replay-onboarding'),
                      icon: PhosphorIconsDuotone.arrowCounterClockwise,
                      title: 'Revoir la présentation',
                      subtitle: 'Les quatre écrans du premier lancement',
                      isDark: isDark,
                      onTap: () => _replayOnboarding(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '© KERNEL FORGE · Yaoundé',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Écusson, nom et version.
class _VersionCard extends StatelessWidget {
  const _VersionCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _AboutCard(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurfaceMuted : AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkBorder : AppColors.inputBorder),
            ),
            child: Image.asset(
              'assets/brand/uniflow_marque.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) =>
                  const PhosphorIcon(PhosphorIconsFill.graduationCap, color: AppColors.primaryBlue),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('UniFlow', style: AppTextStyles.h2.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(appVersionLabel, style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.darkTextMuted : AppColors.textMuted)),
                const SizedBox(height: 6),
                Text(
                  'La plateforme académique de la Faculté des Sciences — web, mobile et bureau, '
                  'sur Firebase Auth et Cloud Firestore.',
                  style: AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La startup qui fabrique UniFlow : logo, texte, et le fondateur qui en
/// parle avec Uni.
class _KernelForgeCard extends StatelessWidget {
  const _KernelForgeCard();

  @override
  Widget build(BuildContext context) {
    return _AboutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurfaceMuted : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkBorder : AppColors.inputBorder),
                ),
                child: Image.asset(
                  'assets/logos/kernel_forge.webp',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const PhosphorIcon(PhosphorIconsFill.rocketLaunch, color: AppColors.primaryBlue),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LA STARTUP QUI LE FABRIQUE', style: AppTextStyles.overline),
                    SizedBox(height: 2),
                    Text('KERNEL FORGE', style: AppTextStyles.h2),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(kernelForgeDescription, style: AppTextStyles.body),
          const SizedBox(height: 18),
          const Text('LE FONDATEUR ET UNI', textAlign: TextAlign.center, style: AppTextStyles.overline),
          const SizedBox(height: 10),
          const MascotDialogue(
            lines: aboutDialogue,
            figureHeight: 118,
            archlordPose: ArchlordPose.laptop,
            uniPose: UniPose.pointing,
          ),
          const SizedBox(height: 14),
          const Center(child: ArchlordUniFistbump(size: 120)),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;

  const _LinkTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconTile(icon: icon, color: AppColors.primaryBlue, variant: IconTileVariant.soft, size: IconTile.dense),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary)),
      trailing: PhosphorIcon(PhosphorIconsBold.caretRight, size: 18, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
      onTap: onTap,
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : AppColors.cardWhite,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

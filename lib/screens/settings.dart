import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../offline/offline_settings_section.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/phosphor.dart';

import '../app_info.dart';
import '../services/profile_photo_service.dart';
import '../utils/avatar.dart';
import '../widgets/common.dart';
import '../widgets/uni_icons.dart';
import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../providers/session_controller.dart';
import 'delete_account.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploading = false;
  String? _photoError;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Vous devrez ressaisir vos identifiants pour revenir.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Se déconnecter', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    // Séquence unique (session serveur, cookies, providers, fichiers) : voir
    // `SessionController`. La garde du routeur renvoie ensuite à la connexion.
    await ref.read(sessionControllerProvider).signOut();
  }

  Future<void> _pickAndUpload() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _photoError = null);

    final ImagePicker picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      // Le redimensionnement évite d'envoyer une photo de 12 Mpx alors que
      // l'avatar s'affiche au plus en 96 px : le quota du bucket et la
      // connexion de l'utilisateur en profitent tous les deux.
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
    );
    if (picked == null) return;

    final invalid = validateAvatarPath(picked.path);
    if (invalid != null) {
      setState(() => _photoError = invalid);
      return;
    }

    setState(() => _uploading = true);
    try {
      await ref.uploadAvatar(File(picked.path), user);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo de profil mise à jour.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _photoError = error.toString());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removePhoto() async {
    final user = ref.read(currentUserProvider);
    if (user == null || user.avatarFileId == null || user.avatarFileId!.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retirer la photo ?'),
        content: const Text('Vos initiales réapparaîtront à la place.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retirer', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _uploading = true;
      _photoError = null;
    });
    try {
      await ref.removeAvatar(user);
    } catch (error) {
      if (mounted) setState(() => _photoError = error.toString());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final hasPhoto = user?.avatarFileId != null && user!.avatarFileId!.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    return Column(
      children: [
        const GradientHeader(title: 'Réglages', subtitle: 'Préférences de l\'application'),
        Expanded(
          child: ListView(
            padding: AppInsets.pageList,
            children: [
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: _PhotoAvatar(
                        initials: user == null ? '?' : initialsOf(user.name),
                        avatarFileId: user?.avatarFileId,
                        uploading: _uploading,
                      ),
                      title: Text(user?.name ?? 'Non connecté', style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary)),
                      subtitle: Text(
                        user == null ? 'Aucune session active' : '${user.role} · ${user.email}',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ),
                    if (user != null) ...[
                      const SizedBox(height: 8),
                      // `Wrap` et non `Row` : « Changer la photo » et « Retirer »
                      // ne tiennent pas sur une même ligne à 320 px de large, et
                      // la ligne débordait de 44 px. Ici le second bouton passe
                      // simplement à la ligne suivante.
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _uploading ? null : _pickAndUpload,
                            icon: const PhosphorIcon(PhosphorIconsBold.camera, size: 18),
                            label: Text(hasPhoto ? 'Changer la photo' : 'Ajouter une photo'),
                          ),
                          if (hasPhoto)
                            TextButton(
                              onPressed: _uploading ? null : _removePhoto,
                              child: const Text('Retirer', style: TextStyle(color: AppColors.danger)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'JPEG, PNG ou WebP · 5 Mo maximum',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                      if (_photoError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _photoError!,
                          style: const TextStyle(fontSize: 12, color: AppColors.danger),
                        ),
                      ],
                    ],
                    const OfflineSettingsSection(),
                    Divider(height: 24, color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
                    Divider(height: 1, color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const IconTile(
                          icon: PhosphorIconsDuotone.usersFour,
                          color: AppColors.primaryBlue,
                          variant: IconTileVariant.soft,
                          size: IconTile.dense),
                      title: const Text('L\'Équipe KERNEL FORGE'),
                      trailing:
                          const PhosphorIcon(PhosphorIconsBold.caretRight, size: 18, color: AppColors.textSecondary),
                      onTap: () => GoRouter.of(context).push('/equipe'),
                    ),
                    Divider(height: 1, color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
                    ListTile(
                      key: const ValueKey('settings-about'),
                      contentPadding: EdgeInsets.zero,
                      leading: const IconTile(
                          icon: PhosphorIconsDuotone.info,
                          color: AppColors.primaryBlue,
                          variant: IconTileVariant.soft,
                          size: IconTile.dense),
                      title: const Text('À propos d\'UniFlow'),
                      subtitle: const Text(appVersionLabel, style: TextStyle(fontSize: 12)),
                      trailing:
                          const PhosphorIcon(PhosphorIconsBold.caretRight, size: 18, color: AppColors.textSecondary),
                      onTap: () => GoRouter.of(context).push('/a-propos'),
                    ),
                    if (user != null) ...[
                      Divider(height: 1, color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const IconTile(
                            icon: PhosphorIconsDuotone.signOut,
                            color: AppColors.danger,
                            variant: IconTileVariant.soft,
                            size: IconTile.dense),
                        title: const Text('Se déconnecter', style: TextStyle(color: AppColors.danger)),
                        onTap: _logout,
                      ),
                      Divider(height: 1, color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const IconTile(
                            icon: PhosphorIconsDuotone.trash,
                            color: AppColors.textMuted,
                            variant: IconTileVariant.soft,
                            size: IconTile.dense),
                        title: const Text('Supprimer mon compte'),
                        subtitle: Text('Définitif, en deux confirmations', style: TextStyle(fontSize: 12, color: textMuted)),
                        trailing:
                            const PhosphorIcon(PhosphorIconsBold.caretRight, size: 18, color: AppColors.textSecondary),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// L'avatar du profil, surmonté d'un voile pendant le téléversement pour que
/// l'attente soit visible sans masquer l'image en cours de remplacement.
class _PhotoAvatar extends StatelessWidget {
  final String initials;
  final String? avatarFileId;
  final bool uploading;

  const _PhotoAvatar({
    required this.initials,
    required this.avatarFileId,
    required this.uploading,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Avatar(initials: initials, avatarFileId: avatarFileId, size: 52);
    if (!uploading) return avatar;

    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          avatar,
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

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
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

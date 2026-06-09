// Écran profil : stats, avatar, admin et zone danger (MDP / suppression).
// Agrège profileProvider, isAdminProvider et actions auth sensibles.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/auth_validation.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/auth_error_message.dart';
import '../../../shared/widgets/app_page_scaffold.dart';
import '../../../shared/widgets/rank_badge.dart';
import '../../admin/data/admin_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../data/profile_repository.dart';
import 'editable_profile_avatar.dart';

// --- Écran principal ---

/// Page profil du joueur connecté : identité, stats, admin et compte.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final isAdmin = ref.watch(isAdminProvider);
    return AppPageScaffold(
      title: 'Profil',
      subtitle: 'Statistiques, securite et gestion du compte.',
      actions: [
        // Déconnexion immédiate + redirection vers sign-in
        IconButton(
          tooltip: 'Deconnexion',
          onPressed: () async {
            await ref.read(authRepositoryProvider).signOut();
            if (context.mounted) context.go('/sign-in');
          },
          icon: const Icon(Icons.logout),
        ),
      ],
      body: profile.when(
        data: (row) {
          if (row == null) {
            return const AppEmptyState(
              icon: Icons.person_off_outlined,
              message: 'Profil introuvable.',
            );
          }
          // Extraction des champs affichés dans l'UI
          final elo = row['elo'];
          final wins = row['wins'];
          final streak = row['win_streak'];
          final bestStreak = row['best_streak'];
          final rank = row['rank'] as String;
          final avatarUrl = row['avatar_url'] as String?;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // --- Carte identité : avatar, pseudo, rang ---
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Layout vertical sur petit écran, horizontal sinon
                      final narrow = constraints.maxWidth < 520;
                      final pseudo = row['pseudo'] as String;
                      if (narrow) {
                        return Column(
                          children: [
                            EditableProfileAvatar(
                              pseudo: pseudo,
                              avatarUrl: avatarUrl,
                              size: 96,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              pseudo,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Appuie sur la photo pour la modifier',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            RankIcon(rank: rank, size: 160),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          EditableProfileAvatar(
                            pseudo: pseudo,
                            avatarUrl: avatarUrl,
                            size: 88,
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pseudo,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Appuie sur la photo pour la modifier',
                                  style:
                                      Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          RankIcon(rank: rank, size: 160),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // --- Grille de stats (2×2) ---
              Row(
                children: [
                  Expanded(
                    child: _StatCard(label: 'Elo', value: '$elo'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(label: 'Victoires', value: '$wins'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(label: 'Win streak', value: '$streak'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Best streak',
                      value: '$bestStreak',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // --- Lien panneau admin (réservé aux comptes autorisés) ---
              isAdmin.when(
                data: (allowed) {
                  if (!allowed) return const SizedBox.shrink();
                  return Column(
                    children: [
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.15),
                            child: const Icon(
                              Icons.admin_panel_settings_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          title: const Text(
                            'Panneau admin',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Statistiques globales de la plateforme',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/admin'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              // --- Zone danger : MDP et suppression de compte ---
              Card(
                color: const Color(0xFFFFF3F3),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Danger Zone',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.red.shade800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showChangePasswordDialog(context, ref),
                          icon: const Icon(Icons.lock_reset),
                          label: const Text('Changer mon mot de passe'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _confirmDeleteAccount(context, ref),
                          icon: const Icon(Icons.delete_forever),
                          label: const Text(
                            'Supprimer mon compte et mes donnees',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const AppLoadingView(),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          message: 'Erreur profil: $error',
        ),
      ),
    );
  }

  // --- Changement de mot de passe ---

  /// Dialogue de changement de mot de passe (re-auth par email + MDP actuel).
  Future<void> _showChangePasswordDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final currentPasswordController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    bool obscureCurrent = true;
    bool obscurePassword = true;
    bool obscureConfirm = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Changer le mot de passe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentPasswordController,
                obscureText: obscureCurrent,
                decoration: InputDecoration(
                  labelText: 'Mot de passe actuel',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setStateDialog(() => obscureCurrent = !obscureCurrent),
                    icon: Icon(
                      obscureCurrent ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  hintText: 'Au moins 8 caracteres',
                  suffixIcon: IconButton(
                    onPressed: () => setStateDialog(
                      () => obscurePassword = !obscurePassword,
                    ),
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmController,
                obscureText: obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setStateDialog(() => obscureConfirm = !obscureConfirm),
                    icon: Icon(
                      obscureConfirm ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    final password = passwordController.text;
    final passwordConfirm = confirmController.text;
    // Validation locale avant appel auth (longueur, correspondance)
    final passwordError = AuthValidation.passwordChangeError(
      password,
      passwordConfirm,
    );
    if (passwordError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(passwordError)),
      );
      return;
    }
    final email = ref.read(authRepositoryProvider).currentUser?.email;
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Compte sans email : impossible de changer le mot de passe ici.',
          ),
        ),
      );
      return;
    }

    try {
      await ref.read(authRepositoryProvider).changePassword(
            email: email,
            currentPassword: currentPasswordController.text,
            newPassword: password.trim(),
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mot de passe mis a jour.')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(formatAuthError(error))),
      );
    }
  }

  // --- Suppression de compte ---

  /// Confirmation puis suppression définitive du compte et des données.
  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer definitivement le compte ?'),
        content: const Text(
          'Cette action est irreversible. Tes donnees personnelles seront supprimees.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(authRepositoryProvider).deleteMyAccountAndData();
      await ref.read(authRepositoryProvider).signOut();
      if (!context.mounted) return;
      context.go('/sign-in');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Compte supprime.')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur suppression compte: $error')),
      );
    }
  }
}

// --- Widget stat ---

/// Carte compacte pour une statistique (Elo, victoires, streaks…).
class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  /// Libellé de la stat (ex. « Elo », « Victoires »).
  final String label;
  /// Valeur formatée en chaîne pour l'affichage.
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

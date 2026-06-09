// =============================================================================
// auth_page_layout.dart — Mise en page des écrans d'authentification
// =============================================================================
// Écrans concernés : connexion, inscription, réinitialisation mot de passe.
// Layout responsive à deux modes :
//   • Mobile (< 860 px)  : logo centré + carte formulaire empilés verticalement
//   • Bureau (≥ 860 px)  : panneau marque à gauche + carte formulaire à droite
// Largeur max formulaire mobile : [AppTheme.authFormMaxWidth].
// Largeur max layout bureau     : 980 px (Row deux colonnes égales).
// =============================================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'bb_rank_logo.dart';

/// Layout partagé inscription / connexion / reset : panneau marque + formulaire.
///
/// Paramètres :
///   • [title]    — titre affiché en tête de la carte formulaire.
///   • [subtitle] — description ou consigne sous le titre.
///   • [child]    — champs et boutons du formulaire (TextField, ElevatedButton…).
///   • [showBack] — affiche un bouton retour (pop GoRouter) si `true`.
class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  /// Active le bouton « retour » en haut de la carte (navigation arrière).
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.authBackground(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              // --- Mesure locale pour basculer mobile / bureau ---
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Breakpoint bureau : ≥ 860 px → disposition deux colonnes.
                  final wide = constraints.maxWidth >= 860;

                  // ==========================================================
                  // BRANCHE BUREAU — Panneau marque + carte formulaire côte à côte
                  // ==========================================================
                  if (wide) {
                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 980),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _BrandPanel()),
                          const SizedBox(width: 32),
                          Expanded(
                            child: _FormCard(
                              title: title,
                              subtitle: subtitle,
                              showBack: showBack,
                              child: child,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // ==========================================================
                  // BRANCHE MOBILE — Logo + carte formulaire empilés
                  // ==========================================================
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTheme.authFormMaxWidth,
                    ),
                    child: Column(
                      children: [
                        const BBRankLogo(size: LogoSize.medium, light: true),
                        const SizedBox(height: 24),
                        _FormCard(
                          title: title,
                          subtitle: subtitle,
                          showBack: showBack,
                          child: child,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Colonne gauche (bureau uniquement) : logo, accroche marketing et points forts.
///
/// Fond semi-transparent via [AppTheme.brandPanelOverlay] pour effet de profondeur
/// sur le dégradé d'arrière-plan.
class _BrandPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: AppTheme.brandPanelOverlay(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Identité visuelle grande taille ---
          const BBRankLogo(size: LogoSize.large, light: true),
          const SizedBox(height: 28),
          // --- Accroche principale ---
          Text(
            'Le basket urbain,\norganise comme un jeu video.',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  height: 1.15,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Files d\'attente sur les terrains publics, equipes, matchs valides et classement Elo.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                ),
          ),
          const SizedBox(height: 32),
          // --- Liste des fonctionnalités clés ---
          const _FeatureLine(
            icon: Icons.location_on_outlined,
            text: 'Rejoins un terrain a moins de 100 m',
          ),
          const SizedBox(height: 12),
          const _FeatureLine(
            icon: Icons.groups_outlined,
            text: 'Cree ton equipe 1v1 a 5v5',
          ),
          const SizedBox(height: 12),
          const _FeatureLine(
            icon: Icons.emoji_events_outlined,
            text: 'Monte en rang : Argent, Or, Diamant, Elite',
          ),
        ],
      ),
    );
  }
}

/// Ligne de fonctionnalité : icône primaire + texte descriptif.
class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}

/// Carte blanche Material contenant le formulaire d'authentification.
///
/// Paramètres :
///   • [title], [subtitle] — en-têtes textuels de la carte.
///   • [child]             — widgets du formulaire injectés par l'appelant.
///   • [showBack]          — contrôle la visibilité du bouton retour.
class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.showBack,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- Navigation arrière optionnelle (GoRouter pop) ---
            if (showBack)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.background,
                  ),
                ),
              ),
            // --- Titres de la carte ---
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(subtitle),
            const SizedBox(height: 24),
            // --- Contenu formulaire fourni par l'appelant ---
            child,
          ],
        ),
      ),
    );
  }
}

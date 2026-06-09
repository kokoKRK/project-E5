// =============================================================================
// bb_rank_logo.dart — Logo horizontal BB-Rank (icône basket + typographie)
// =============================================================================
// Composant d'identité visuelle réutilisé dans :
//   • En-têtes de pages internes (taille small, variante light)
//   • Écrans d'authentification mobile (medium, light)
//   • Panneau marque bureau (large, light)
// Trois tailles prédéfinies via [LogoSize] ; la variante [light] adapte couleurs
// et ombres pour un rendu lisible sur fond sombre (dégradé navy).
// Pas de breakpoint interne — la taille est choisie par le parent.
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Logo horizontal : pastille dégradée + texte « BB-Rank » + slogan optionnel.
///
/// Paramètres :
///   • [size]  — échelle globale (icône, typo, visibilité du slogan).
///   • [light] — `true` : palette claire pour fond sombre ; `false` : thème clair.
class BBRankLogo extends StatelessWidget {
  const BBRankLogo({
    super.key,
    this.size = LogoSize.medium,
    this.light = false,
  });

  final LogoSize size;
  /// Variante pour fond sombre : texte blanc, pas d'ombre portée sur la pastille.
  final bool light;

  @override
  Widget build(BuildContext context) {
    // --- Dimensions dérivées de [size] ---
    final iconSize = switch (size) {
      LogoSize.small => 28.0,
      LogoSize.medium => 40.0,
      LogoSize.large => 52.0,
    };
    final titleStyle = switch (size) {
      LogoSize.small => Theme.of(context).textTheme.titleMedium,
      LogoSize.medium => Theme.of(context).textTheme.headlineSmall,
      LogoSize.large => Theme.of(context).textTheme.headlineMedium,
    };

    // --- Palette foreground selon variante claire / sombre ---
    final fg = light ? Colors.white : AppColors.textPrimary;
    final accent = light ? Colors.white : AppColors.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // --- Pastille icône avec dégradé et ombre conditionnelle ---
        Container(
          width: iconSize + 12,
          height: iconSize + 12,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: light
                  ? [Colors.white.withValues(alpha: 0.25), accent]
                  : [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(14),
            // Ombre uniquement en mode non-light (fond clair).
            boxShadow: light
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Icon(
            Icons.sports_basketball_rounded,
            color: light ? AppColors.navy : Colors.white,
            size: iconSize * 0.55,
          ),
        ),
        const SizedBox(width: 12),
        // --- Bloc typographique : nom de marque + slogan ---
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'BB-Rank',
              style: titleStyle?.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            // Slogan masqué en taille small (manque d'espace en en-tête).
            if (size != LogoSize.small)
              Text(
                'Streetball organise',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: light
                          ? Colors.white.withValues(alpha: 0.75)
                          : AppColors.textMuted,
                    ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Tailles prédéfinies du logo selon le contexte d'affichage.
///
///   • [small]  — en-tête de page interne (compact).
///   • [medium] — écran auth mobile (équilibré).
///   • [large]  — panneau marque bureau (impact visuel).
enum LogoSize { small, medium, large }

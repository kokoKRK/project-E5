// =============================================================================
// rank_badge.dart — Widgets d'affichage des rangs Elo (Argent, Or, Diamant, Elite)
// =============================================================================
// Famille de composants liés aux assets PNG définis dans [RankAssets] :
//   • [RankIcon]   — icône PNG seule, taille libre en pixels
//   • [RankBadge]  — icône + libellé optionnel (horizontal ou vertical)
//   • [RankInline] — raccourci icône seule pour listes d'équipes
//   • [AppChip]    — chip générique icône + texte (stats, métadonnées)
// Normalisation du rang via [RankAssets.normalize] avant affichage.
// Pas de breakpoints : les tailles sont fixées par enum ou paramètre [size].
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/domain/rank_assets.dart';
import '../../core/theme/app_theme.dart';

/// Tailles prédéfinies pour [RankBadge] (icône PNG associée).
enum RankBadgeSize { small, medium, large, xlarge }

/// Icône de rang PNG centrée, sans cadre ni libellé.
///
/// Paramètres :
///   • [rank] — libellé brut du rang (normalisé en interne).
///   • [size] — côté du carré en logical pixels (défaut 48).
class RankIcon extends StatelessWidget {
  const RankIcon({
    super.key,
    required this.rank,
    this.size = 48,
  });

  final String rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = RankAssets.normalize(rank);
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Image.asset(
          RankAssets.imageAssetFor(label),
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          // Fallback Material si l'asset PNG est introuvable.
          errorBuilder: (_, _, _) => Icon(
            Icons.military_tech_outlined,
            size: size * 0.85,
            color: RankBadge.colorFor(label),
          ),
        ),
      ),
    );
  }
}

/// Badge de rang combinant icône PNG et libellé textuel optionnel.
///
/// Paramètres :
///   • [rank]        — rang du joueur / équipe (chaîne brute).
///   • [size]        — échelle prédéfinie via [RankBadgeSize].
///   • [showLabel]   — affiche le nom du rang à côté ou sous l'icône.
///   • [labelBelow]  — `true` : Column (icône au-dessus) ; `false` : Row.
class RankBadge extends StatelessWidget {
  const RankBadge({
    super.key,
    required this.rank,
    this.size = RankBadgeSize.medium,
    this.showLabel = false,
    this.labelBelow = true,
  });

  final String rank;
  final RankBadgeSize size;
  /// Affiche le nom du rang à côté ou sous l'icône.
  final bool showLabel;
  /// Orientation du libellé : vertical (`true`) ou horizontal (`false`).
  final bool labelBelow;

  /// Couleur d'accent associée à chaque rang normalisé (UI, fallback icône).
  static Color colorFor(String rank) {
    return switch (RankAssets.normalize(rank)) {
      'Or' => const Color(0xFFD4A017),
      'Diamant' => const Color(0xFF3B82F6),
      'Elite' => const Color(0xFF8B5CF6),
      _ => const Color(0xFF94A3B8), // Argent et défaut
    };
  }

  /// Taille de l'icône PNG dérivée de [size] (non proportionnelle au paramètre libre).
  double get _iconSize => switch (size) {
        RankBadgeSize.small => 88,
        RankBadgeSize.medium => 96,
        RankBadgeSize.large => 120,
        RankBadgeSize.xlarge => 160,
      };

  @override
  Widget build(BuildContext context) {
    final label = RankAssets.normalize(rank);
    final icon = RankIcon(rank: label, size: _iconSize);

    // --- Mode icône seule (pas de libellé textuel) ---
    if (!showLabel) return icon;

    final name = Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: colorFor(label),
            fontWeight: FontWeight.w800,
          ),
    );

    // --- Disposition verticale : icône puis texte ---
    if (labelBelow) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 6),
          name,
        ],
      );
    }

    // --- Disposition horizontale : icône puis texte sur la même ligne ---
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 8),
        name,
      ],
    );
  }
}

/// Variante compacte pour listes d'équipes : icône seule (nom déjà sur l'image PNG).
///
/// Paramètres :
///   • [rank] — rang brut à normaliser.
///   • [size] — côté de l'icône (défaut 40 px, plus petit que [RankBadge]).
class RankInline extends StatelessWidget {
  const RankInline({super.key, required this.rank, this.size = 40});

  final String rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    return RankIcon(rank: rank, size: size);
  }
}

/// Chip générique : petite icône + libellé (statistiques, métadonnées diverses).
///
/// Paramètres :
///   • [icon]  — icône Material affichée à gauche.
///   • [label] — texte court du chip.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(
                alpha: 0.5,
              ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

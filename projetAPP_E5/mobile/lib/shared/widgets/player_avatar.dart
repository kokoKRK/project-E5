// =============================================================================
// player_avatar.dart — Avatar circulaire d'un joueur
// =============================================================================
// Affichage prioritaire :
//   1. Photo distante ([avatarUrl]) si URL non vide → [Image.network]
//   2. Sinon image locale assets/img/profil.png + initiale du pseudo
// En cas d'échec réseau ou asset manquant : fond coloré primaire en secours.
// La taille est entièrement paramétrable via [size] (pas de breakpoints internes).
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Avatar joueur circulaire : photo personnalisée ou visuel par défaut + initiale.
///
/// Paramètres :
///   • [pseudo]                 — sert à extraire l'initiale affichée en secours.
///   • [avatarUrl]              — URL de la photo distante (nullable / vide ignoré).
///   • [size]                   — diamètre en logical pixels (défaut 56).
///   • [showInitialWhenDefault] — superpose l'initiale sur l'image par défaut.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.pseudo,
    this.avatarUrl,
    this.size = 56,
    this.showInitialWhenDefault = true,
  });

  final String pseudo;
  final String? avatarUrl;
  /// Diamètre du cercle (largeur = hauteur).
  final double size;
  /// Affiche la première lettre du pseudo sur l'avatar par défaut.
  final bool showInitialWhenDefault;

  /// `true` si une URL d'avatar valide (non vide après trim) est disponible.
  bool get _hasCustomAvatar {
    final url = avatarUrl?.trim();
    return url != null && url.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    // --- Initiale : première lettre du pseudo en majuscule, « ? » si vide ---
    final initial = pseudo.trim().isEmpty
        ? '?'
        : pseudo.trim().substring(0, 1).toUpperCase();

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: _hasCustomAvatar
            // Branche photo distante avec fallback vers avatar par défaut.
            ? Image.network(
                avatarUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _defaultAvatar(initial),
              )
            : _defaultAvatar(initial),
      ),
    );
  }

  /// Avatar par défaut : image locale profil.png + initiale superposée optionnelle.
  ///
  /// [initial] — caractère unique affiché au centre si [showInitialWhenDefault].
  Widget _defaultAvatar(String initial) {
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        // Image asset avec fond coloré en cas d'erreur de chargement.
        Image.asset(
          'assets/img/profil.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: AppColors.primary.withValues(alpha: 0.15),
          ),
        ),
        // Initiale proportionnelle à [size] (≈ 38 % du diamètre).
        if (showInitialWhenDefault)
          Text(
            initial,
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w900,
              fontSize: size * 0.38,
            ),
          ),
      ],
    );
  }
}

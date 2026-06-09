// ---------------------------------------------------------------------------
// Chemins des visuels de rang et normalisation des libellés.
// Couche présentation : mappe le rang métier (EloRules) vers les assets PNG.
// Évite les chaînes magiques dispersées dans les widgets RankBadge, profil, etc.
// ---------------------------------------------------------------------------

/// Chemins des visuels de rang et helpers d'affichage.
abstract final class RankAssets {
  /// Badge rang Argent (défaut si rang inconnu).
  static const argent = 'assets/img/argentRank.png';
  static const or = 'assets/img/orRank.png';
  static const diamant = 'assets/img/diamantRank.png';
  static const elite = 'assets/img/eliteRank.png';

  /// Uniformise le libellé (casse, alias) pour comparaison fiable.
  static String normalize(String rank) {
    final trimmed = rank.trim();
    if (trimmed.isEmpty) return 'Argent';
    final lower = trimmed.toLowerCase();
    if (lower == 'or') return 'Or';
    if (lower == 'argent') return 'Argent';
    if (lower == 'diamant') return 'Diamant';
    if (lower == 'elite') return 'Elite';
    return trimmed;
  }

  /// Retourne l'asset PNG correspondant au rang (fallback Argent).
  static String imageAssetFor(String rank) {
    return switch (normalize(rank)) {
      'Or' => or,
      'Diamant' => diamant,
      'Elite' => elite,
      _ => argent,
    };
  }
}

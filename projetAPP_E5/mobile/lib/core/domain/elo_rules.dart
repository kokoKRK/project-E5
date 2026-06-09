// ---------------------------------------------------------------------------
// Système Elo / rangs — miroir de la base PostgreSQL.
// Les paliers et le +5 / -5 sont définis en SQL (migration 005, compute_rank).
// Dupliqué ici pour tests Flutter ET cohérence avec business_rules.sql.
// ---------------------------------------------------------------------------

/// Règles Elo alignées sur `public.compute_rank` et `apply_elo_and_stats`.
abstract final class EloRules {
  /// Gain Elo après une victoire (identique côté SQL).
  static const int winDelta = 5;

  /// Perte Elo après une défaite (plancher à minElo).
  static const int lossDelta = -5;

  /// Score minimum affiché (spec : l'Elo ne descend pas sous 0).
  static const int minElo = 0;

  /// Calcule le rang affiché (Argent, Or, Diamant, Elite — pas de Rookie).
  /// Mêmes seuils que `public.compute_rank` (migration 019).
  static String computeRank(int elo) {
    if (elo >= 750) return 'Elite';
    if (elo >= 500) return 'Diamant';
    if (elo >= 250) return 'Or';
    return 'Argent';
  }

  /// Simule la mise à jour après un match (victoire +5, défaite -5).
  /// Utile pour les tests ; en prod c'est le trigger SQL qui applique.
  static int applyMatchDelta(int currentElo, {required bool isWin}) {
    final delta = isWin ? winDelta : lossDelta;
    final next = currentElo + delta;
    // Plancher : pas de score négatif.
    return next < minElo ? minElo : next;
  }
}

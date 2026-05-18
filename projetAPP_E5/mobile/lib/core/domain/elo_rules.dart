// ---------------------------------------------------------------------------
// Système Elo / rangs — miroir de la base PostgreSQL
// ---------------------------------------------------------------------------
// Les paliers et le +5 / -5 sont définis en SQL (migration 005, fonction
// compute_rank et apply_elo_and_stats). Je duplique la logique ici pour
// tester côté Flutter ET côté SQL (supabase/tests/business_rules.sql).
// Si les deux jeux de tests passent, client et serveur restent cohérents.
// ---------------------------------------------------------------------------

/// Règles Elo alignées sur `public.compute_rank` et `apply_elo_and_stats`.
abstract final class EloRules {
  static const int winDelta = 5;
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
    return next < minElo ? minElo : next;
  }
}

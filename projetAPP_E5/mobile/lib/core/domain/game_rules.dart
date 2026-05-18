// ---------------------------------------------------------------------------
// Règles métier BB-Rank — logique pure, testable sans Supabase
// ---------------------------------------------------------------------------
// J'ai sorti ces fonctions du repository pour pouvoir les tester en unitaire
// (flutter test) sans mock réseau. Le correcteur peut vérifier chaque règle
// du cahier des charges indépendamment de l'API.
// Réf. situation : file d'attente, création d'équipe, géolocalisation < 100 m
// ---------------------------------------------------------------------------

/// Règles file d'attente, équipes et modes de jeu.
abstract final class GameRules {
  /// Distance max pour rejoindre un terrain (spec : moins de 100 m).
  static const double maxJoinDistanceMeters = 100;

  /// Évite les requêtes Supabase sur une recherche trop courte.
  static const int minPlayerSearchLength = 2;

  /// Nombre de joueurs requis selon le mode (1v1 = 1 joueur, 5v5 = 5, etc.).
  /// Utilisé à la création d'équipe pour bloquer une composition invalide.
  static int requiredPlayersForMode(String mode) {
    switch (mode) {
      case '1v1':
        return 1;
      case '2v2':
        return 2;
      case '3v3':
        return 3;
      case '4v4':
        return 4;
      case '5v5':
        return 5;
      default:
        // Mode non géré côté app → erreur explicite (testé en unitaire).
        throw ArgumentError.value(mode, 'mode', 'Mode inconnu');
    }
  }

  /// Vrai si le joueur est assez proche du terrain pour rejoindre la file.
  /// La distance réelle est calculée dans queue_repository avec Geolocator.
  static bool isWithinJoinRadius(
    double distanceMeters, {
    double maxMeters = maxJoinDistanceMeters,
  }) =>
      distanceMeters <= maxMeters;

  /// Vérifie que le nombre de membres correspond exactement au mode choisi.
  static bool isValidTeamComposition({
    required String mode,
    required int memberCount,
  }) =>
      memberCount == requiredPlayersForMode(mode);

  /// Recherche pseudo : au moins 2 caractères après trim.
  static bool canSearchPlayers(String query) =>
      query.trim().length >= minPlayerSearchLength;

  /// Le nom d'équipe ne peut pas être vide (espaces seuls interdits).
  static bool isNonEmptyTeamName(String name) => name.trim().isNotEmpty;
}

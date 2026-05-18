// ---------------------------------------------------------------------------
// Validation formulaires auth (côté client)
// ---------------------------------------------------------------------------
// Contrôles avant appel Supabase : évite des requêtes inutiles et donne
// un message clair à l'utilisateur (zone danger profil, futur inscription).
// Testé dans test/unit/auth_validation_test.dart
// ---------------------------------------------------------------------------

/// Validation mot de passe et email avant envoi au backend.
abstract final class AuthValidation {
  static const int minPasswordLength = 8;

  /// Retourne null si OK, sinon le message d'erreur à afficher dans un SnackBar.
  /// Utilisé sur l'écran profil pour le changement de mot de passe.
  static String? passwordChangeError(String password, String confirm) {
    final trimmed = password.trim();
    final confirmTrimmed = confirm.trim();
    if (trimmed.length < minPasswordLength) {
      return 'Le mot de passe doit faire 8 caracteres minimum.';
    }
    if (trimmed != confirmTrimmed) {
      return 'Les deux mots de passe ne correspondent pas.';
    }
    return null;
  }

  /// Contrôle basique du format email (inscription / reset mot de passe).
  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }
}

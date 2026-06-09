// ---------------------------------------------------------------------------
// Traduction des erreurs Supabase Auth en messages utilisateur (français).
// Centralise le mapping message technique → texte lisible pour les SnackBars.
// Appelé depuis les écrans auth et profil après chaque catch.
// ---------------------------------------------------------------------------

/// Traduit les erreurs Supabase Auth en messages lisibles.
String formatAuthError(Object error) {
  final message = error.toString();

  // Réseau / projet Supabase injoignable
  if (message.contains('Failed to fetch') ||
      message.contains('AuthRetryableFetchException') ||
      message.contains('ClientException')) {
    return 'Impossible de joindre Supabase. Verifie ta connexion internet, '
        'que le projet est actif sur supabase.com (non supprime / non en pause), '
        'et que SUPABASE_URL dans la config est correct.';
  }
  // Clé API invalide (mauvaise anon key ou projet supprimé)
  if (message.contains('Invalid API key') || message.contains('401')) {
    return 'Cle API Supabase invalide. Utilise la cle "anon public" (JWT) '
        'dans Project Settings > API.';
  }
  // Email non confirmé (inscription avec confirmation activée)
  if (message.contains('email_not_confirmed')) {
    return 'Email non confirme. Desactive la confirmation en dev ou confirme '
        'le compte dans Authentication > Users.';
  }
  // Changement de mot de passe : identique à l'ancien
  if (message.contains('same_password') ||
      message.contains('New password should be different')) {
    return 'Le nouveau mot de passe doit etre different de l\'ancien.';
  }
  // Ré-authentification échouée (profil : ancien MDP incorrect)
  if (message.contains('invalid_credentials') ||
      message.contains('Invalid login credentials')) {
    return 'Mot de passe actuel incorrect.';
  }
  // Message déjà formaté côté app (inscription avec confirmation email)
  if (message.contains('Verifie ton email')) {
    return message;
  }
  // Confirmation email requise avant connexion
  if (message.contains('confirmation email') ||
      message.contains('email_not_confirmed')) {
    return 'Confirme ton email (lien recu par mail) puis reconnecte-toi.';
  }
  // Fallback : message brut (souvent utile en dev)
  return message;
}

// ---------------------------------------------------------------------------
// Variables d'environnement compilées (--dart-define).
// Source unique pour Supabase et l'URL publique du site (liens email).
// Pas de fichier .env : les valeurs sont injectées au build (local / Netlify).
// ---------------------------------------------------------------------------

/// Config Supabase + URL publique (Netlify) pour les liens email (reset MDP).
///
/// Local :
/// flutter run -d chrome
///   --dart-define=SUPABASE_URL=https://XXX.supabase.co
///   --dart-define=SUPABASE_ANON_KEY=eyJ...
///   --dart-define=SITE_URL=http://localhost:8080
///
/// Netlify : variables SUPABASE_* + SITE_URL=$URL dans le build (voir netlify.toml).
class Env {
  /// URL du projet Supabase
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR_PROJECT.supabase.co',
  );

  /// Clé publique « anon » (JWT) — safe côté client, RLS côté serveur.
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR_ANON_KEY',
  );

  /// URL du site déployé (sans slash final). Ex. https://bb-rank.netlify.app
  static const siteUrl = String.fromEnvironment(
    'SITE_URL',
    defaultValue: '',
  );

  /// Vrai si les placeholders par défaut ont été remplacés au build.
  static bool get isConfigured =>
      !supabaseUrl.contains('YOUR_PROJECT') && supabaseAnonKey != 'YOUR_ANON_KEY';

  /// URL de retour après clic sur le mail « mot de passe oublié ».
  /// Null si SITE_URL non défini (redirect Supabase ignoré).
  static String? get passwordResetRedirectTo {
    final base = siteUrl.trim();
    if (base.isEmpty) return null;
    // Normalise pour éviter un double slash avant /reset-password.
    final normalized = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    return '$normalized/reset-password';
  }
}

// ---------------------------------------------------------------------------
// Définition des routes GoRouter et écoute des événements auth Supabase.
//
// Cartographie des chemins :
//   /auth              → AuthGatePage (splash + redirect session)
//   /sign-in, /sign-up → formulaires email/mot de passe
//   /reset-password    → nouveau MDP après lien email Supabase
//   /                  → MainShell (bottom nav : terrains, équipes, classement, profil)
//   /court/:courtId    → détail terrain (file, match, actions joueur)
//   /admin             → panneau admin (accès si is_admin en BDD)
//
// Sécurité : GoRouter ne bloque pas les routes admin côté client ; la page
// AdminPage vérifie is_current_user_admin. La redirection post-login est dans
// AuthGatePage, pas dans un redirect global ici.
// ---------------------------------------------------------------------------
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/admin/presentation/admin_page.dart';
import '../features/auth/presentation/auth_gate_page.dart';
import '../features/auth/presentation/reset_password_page.dart';
import '../features/auth/presentation/sign_in_page.dart';
import '../features/auth/presentation/sign_up_page.dart';
import '../features/courts/presentation/court_detail_page.dart';
import '../shared/widgets/main_shell.dart';

/// Fournit une instance unique de [GoRouter] pour toute l'application.
///
/// Provider (pas FutureProvider) : le routeur est synchrone une fois créé.
/// L'écoute auth ci-dessous vit dans le même scope que le routeur.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    // Premier écran : résolution de session (splash → redirect vers / ou /sign-in).
    initialLocation: '/auth',
    routes: [
      // --- Routes authentification ---
      GoRoute(path: '/auth', builder: (context, state) => const AuthGatePage()),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInPage(),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpPage(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordPage(),
      ),
      // --- Détail terrain (paramètre dynamique courtId) ---
      // Accessible depuis la liste terrains ; hors du MainShell (pas de bottom nav).
      GoRoute(
        path: '/court/:courtId',
        builder: (_, state) {
          // pathParameters est typé Map<String, String> par go_router.
          return CourtDetailPage(courtId: state.pathParameters['courtId']!);
        },
      ),
      // --- Application connectée (bottom nav via MainShell) ---
      // MainShell héberge les onglets Terrains / Équipes / Classement / Profil.
      GoRoute(path: '/', builder: (context, state) => const MainShell()),
      // Route admin : lien visible uniquement depuis Profil si is_admin = true.
      GoRoute(path: '/admin', builder: (context, state) => const AdminPage()),
    ],
  );

  // --- Écoute globale des événements auth Supabase ---
  // Cas typique : l'utilisateur clique le lien « reset password » dans l'email ;
  // Supabase ouvre l'app (ou web) et émet AuthChangeEvent.passwordRecovery.
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    if (data.event == AuthChangeEvent.passwordRecovery) {
      router.go('/reset-password');
    }
  });

  // Hook Riverpod : pourrait annuler le StreamSubscription au dispose du provider.
  ref.onDispose(() {});

  return router;
});

// ---------------------------------------------------------------------------
// Point d'entrée auth : vérifie la session et redirige.
//
// Flux au démarrage :
//   1. GoRouter ouvre /auth (initialLocation dans router.dart).
//   2. authSessionProvider émet l'état de session Supabase (loading → data).
//   3. Si session valide → context.go('/') ; sinon → context.go('/sign-in').
//   4. Pendant l'attente, _Splash affiche logo + CircularProgressIndicator.
//
// Important : la navigation utilise addPostFrameCallback car context.go
// est interdit pendant le build (assertion Flutter).
// ---------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/bb_rank_logo.dart';
import '../data/auth_repository.dart';

/// Redirige vers l'accueil ou la connexion selon l'état de session.
class AuthGatePage extends ConsumerWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Écoute du flux de session Supabase ---
    final authState = ref.watch(authSessionProvider);

    return authState.when(
      data: (state) {
        // --- Redirection différée (interdit pendant le build) ---
        // session != null : JWT encore valide → accès direct au shell principal.
        if (state.session != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/');
          });
        } else {
          // Pas de session (déconnexion, premier lancement, token expiré).
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/sign-in');
          });
        }
        // On affiche le splash une frame de plus pendant la redirection.
        return const _Splash();
      },
      // Premier tick du stream : session pas encore résolue côté Supabase.
      loading: () => const _Splash(),
      // Erreur réseau ou config Supabase incorrecte (URL/clé).
      error: (error, _) => Scaffold(
        body: Center(child: Text('Erreur auth: $error')),
      ),
    );
  }
}

/// Écran d'attente avec logo et indicateur de chargement.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.authBackground(),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- Logo et spinner ---
              BBRankLogo(size: LogoSize.large, light: true),
              SizedBox(height: 28),
              CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

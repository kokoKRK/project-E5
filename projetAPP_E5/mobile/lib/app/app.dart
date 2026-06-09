// ---------------------------------------------------------------------------
// Racine MaterialApp : thème global et navigation déclarative (GoRouter).
//
// Rôle dans l'architecture :
//   main.dart → initialise Supabase puis monte ProviderScope + BBRankApp.
//   BBRankApp → assemble MaterialApp.router (thème + routes).
//   router.dart → définit les chemins et écoute les événements auth Supabase.
//
// Ce fichier reste volontairement minimal : aucune logique métier, pas d'état
// local. Toute la logique UI vit dans features/ et shared/widgets/.
// ---------------------------------------------------------------------------
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import 'router.dart';

/// Widget racine exposé depuis [main].
///
/// ConsumerWidget car le [GoRouter] est fourni par un Provider Riverpod
/// ([appRouterProvider]) : toute reconstruction du provider recrée le routeur.
class BBRankApp extends ConsumerWidget {
  const BBRankApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Configuration navigation ---
    // ref.watch : si appRouterProvider change, MaterialApp.router est reconstruit.
    final router = ref.watch(appRouterProvider);

    // --- MaterialApp avec routes déclaratives ---
    // routerConfig remplace l'ancien onGenerateRoute / routes Map.
    // Le thème light() applique le dégradé bleu BB-Rank sur toute l'app connectée.
    return MaterialApp.router(
      title: 'BB-Rank',
      debugShowCheckedModeBanner: false, // Masque la bannière « DEBUG » en dev.
      routerConfig: router,
      theme: AppTheme.light(),
    );
  }
}

// =============================================================================
// app_page_background.dart — Fond dégradé réutilisable des pages internes
// =============================================================================
// Wrapper minimaliste : applique le dégradé bleu nuit défini dans [AppTheme]
// sans imposer de structure de layout. Utilisé par [AppPageScaffold] et toute
// page souhaitant le même habillage visuel que les écrans post-connexion.
// Aucun breakpoint ici — le fond couvre 100 % de la zone parente.
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Applique le fond dégradé standard ([AppTheme.pageBackground]) autour de [child].
///
/// Paramètre :
///   • [child] — contenu à superposer au dégradé (Column, ListView, etc.).
class AppPageBackground extends StatelessWidget {
  const AppPageBackground({super.key, required this.child});

  /// Widget enfant positionné au-dessus du dégradé.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // --- Application du dégradé via DecoratedBox (pas de Scaffold ici) ---
    return DecoratedBox(
      decoration: AppTheme.pageBackground(),
      child: child,
    );
  }
}

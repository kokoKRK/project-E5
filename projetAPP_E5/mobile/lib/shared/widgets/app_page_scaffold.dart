// =============================================================================
// app_page_scaffold.dart — Gabarit standard des pages internes authentifiées
// =============================================================================
// Structure verticale commune :
//   1. Fond dégradé ([AppPageBackground])
//   2. En-tête fixe avec logo, titre, sous-titre et actions ([_PageHeader])
//   3. Corps centré et limité en largeur ([AppTheme.maxContentWidth])
// Widgets utilitaires annexes : [AppEmptyState] (liste vide) et [AppLoadingView].
// Le contenu est contraint en largeur sur tous les breakpoints pour lisibilité
// sur grands écrans — pas de layout responsive multi-colonnes ici.
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_page_background.dart';
import 'bb_rank_logo.dart';

/// Scaffold interne : en-tête + corps sur fond dégradé cohérent avec l'auth.
///
/// Paramètres :
///   • [title]    — titre principal affiché dans l'en-tête (obligatoire).
///   • [subtitle] — texte secondaire optionnel sous le titre.
///   • [actions]  — widgets d'action (IconButton, etc.) alignés à droite.
///   • [body]     — contenu principal de la page (scrollable ou non).
///   • [floatingActionButton] — FAB Material optionnel (ex. création d'équipe).
class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    required this.body,
    this.floatingActionButton,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: floatingActionButton,
      body: AppPageBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Bandeau supérieur : logo + titres + actions ---
            _PageHeader(title: title, subtitle: subtitle, actions: actions),
            // --- Corps : centré horizontalement, largeur plafonnée ---
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  // maxContentWidth évite des lignes trop longues sur ultra-wide.
                  constraints: const BoxConstraints(
                    maxWidth: AppTheme.maxContentWidth,
                  ),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bandeau d'en-tête : logo BB-Rank, titre, sous-titre et actions optionnelles.
///
/// Pleine largeur visuelle (fond semi-transparent) mais contenu aligné sur
/// [AppTheme.maxContentWidth] pour cohérence avec le corps de page.
class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    this.subtitle,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo compact, variante claire pour fond sombre.
                const BBRankLogo(size: LogoSize.small, light: true),
                const SizedBox(width: 20),
                // Bloc titre + sous-titre extensible.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: AppTheme.onDarkText,
                            ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.onDarkTextMuted,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Actions : chaque widget re-thémé en blanc pour contraste sur fond sombre.
                if (actions != null)
                  ...actions!.map(
                    (action) => Theme(
                      data: Theme.of(context).copyWith(
                        iconTheme: const IconThemeData(color: Colors.white),
                      ),
                      child: action,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder centré pour listes ou sections sans données.
///
/// Paramètres :
///   • [icon]    — icône illustrative (ex. Icons.groups_outlined).
///   • [message] — texte explicatif affiché sous l'icône.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppTheme.onDarkTextMuted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.onDarkTextMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Indicateur de chargement centré (spinner couleur primaire).
///
/// Utilisé pendant les appels réseau / Firestore en attente de données.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(48),
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

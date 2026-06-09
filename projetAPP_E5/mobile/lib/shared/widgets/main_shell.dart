// =============================================================================
// main_shell.dart — Coque de navigation principale post-authentification
// =============================================================================
// Responsabilité : héberger les 4 onglets métier (Terrains, Équipes, Classement,
// Profil) et basculer automatiquement entre deux paradigmes de navigation :
//   • Mobile / tablette étroite  → NavigationBar en bas (Material 3)
//   • Bureau large (≥ 900 px)     → NavigationRail latéral fixe à gauche
// Seuil secondaire à 1100 px : le rail passe en mode « extended » (labels visibles).
// L'index d'onglet actif est conservé en mémoire locale (_index) ; aucune
// persistance inter-sessions — le shell redémarre toujours sur Terrains (index 0).
// =============================================================================
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/courts/presentation/home_page.dart';
import '../../features/leaderboard/presentation/leaderboard_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/teams/presentation/teams_page.dart';

/// Shell racine affiché après connexion réussie.
///
/// Encapsule la navigation entre les quatre sections principales de l'application.
/// S'adapte au viewport via [LayoutBuilder] sans dépendre de [MediaQuery] directement.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Index de l'onglet / destination actuellement sélectionné (0 = Terrains).
  int _index = 0;

  /// Libellés affichés sous les icônes de la [NavigationBar] mobile uniquement.
  static const _labels = ['Terrains', 'Equipes', 'Classement', 'Profil'];

  /// Instances des pages montées une seule fois (pas de reconstruction à chaque switch).
  final _pages = const [
    HomePage(),
    TeamsPage(),
    LeaderboardPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    // --- Mesure du viewport pour choisir rail vs barre du bas ---
    return LayoutBuilder(
      builder: (context, constraints) {
        // Breakpoint bureau : ≥ 900 px de largeur → rail latéral permanent.
        final useRail = constraints.maxWidth >= 900;

        // ============================================================
        // BRANCHE BUREAU — NavigationRail + zone de contenu étendue
        // ============================================================
        if (useRail) {
          return Scaffold(
            backgroundColor: AppColors.navy,
            body: Row(
              children: [
                // --- Colonne latérale : rail de navigation thématisé ---
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1020),
                    border: Border(
                      right: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: NavigationRailTheme(
                    data: NavigationRailThemeData(
                      backgroundColor: Colors.white.withValues(alpha: 0.06),
                      indicatorColor: AppColors.primary.withValues(alpha: 0.35),
                      selectedIconTheme: const IconThemeData(
                        color: AppColors.primary,
                      ),
                      unselectedIconTheme: IconThemeData(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      selectedLabelTextStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      unselectedLabelTextStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    child: NavigationRail(
                      // Breakpoint secondaire : ≥ 1100 px → labels texte visibles à côté des icônes.
                      extended: constraints.maxWidth >= 1100,
                      selectedIndex: _index,
                      onDestinationSelected: (value) =>
                          setState(() => _index = value),
                      // Logo basket en tête du rail (identité visuelle).
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Icon(
                          Icons.sports_basketball_rounded,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.sports_basketball_outlined),
                          selectedIcon: Icon(Icons.sports_basketball),
                          label: Text('Terrains'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.groups_outlined),
                          selectedIcon: Icon(Icons.groups),
                          label: Text('Equipes'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.leaderboard_outlined),
                          selectedIcon: Icon(Icons.leaderboard),
                          label: Text('Classement'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline),
                          selectedIcon: Icon(Icons.person),
                          label: Text('Profil'),
                        ),
                      ],
                    ),
                  ),
                ),
                // --- Zone principale : page active selon _index ---
                Expanded(child: _pages[_index]),
              ],
            ),
          );
        }

        // ============================================================
        // BRANCHE MOBILE — NavigationBar en bas + contenu plein écran
        // ============================================================
        return Scaffold(
          backgroundColor: Colors.transparent,
          // La page gère son propre fond (dégradé via AppPageScaffold).
          body: _pages[_index],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D1528).withValues(alpha: 0.94),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
            ),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 72,
                backgroundColor: Colors.transparent,
                indicatorColor: AppColors.primary.withValues(alpha: 0.35),
                // Couleur d'icône dynamique selon l'état sélectionné.
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    color: selected
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: 0.55),
                  );
                }),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.55),
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (value) => setState(() => _index = value),
                // Génération dynamique des destinations à partir de _labels.
                destinations: [
                  for (var i = 0; i < _labels.length; i++)
                    NavigationDestination(
                      icon: Icon(_iconFor(i, selected: false)),
                      selectedIcon: Icon(_iconFor(i, selected: true)),
                      label: _labels[i],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Retourne l'icône Material adaptée à l'onglet [index].
  ///
  /// [selected] : `true` → variante pleine (filled), `false` → outline.
  IconData _iconFor(int index, {required bool selected}) {
    return switch (index) {
      0 => selected ? Icons.sports_basketball : Icons.sports_basketball_outlined,
      1 => selected ? Icons.groups : Icons.groups_outlined,
      2 => selected ? Icons.leaderboard : Icons.leaderboard_outlined,
      _ => selected ? Icons.person : Icons.person_outline,
    };
  }
}

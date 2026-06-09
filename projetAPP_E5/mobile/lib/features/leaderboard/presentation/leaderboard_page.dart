// Classement des joueurs par ville ou par terrain.
// Deux vues SQL distinctes : Elo global vs victoires sur un terrain.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_page_scaffold.dart';
import '../../../shared/widgets/player_avatar.dart';
import '../../../shared/widgets/rank_badge.dart';

// --- Providers de données ---

/// Classement par ville (top 50 Elo) — vue `leaderboard_city_view`.
final cityLeaderboardProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return await ref
      .watch(supabaseClientProvider)
      .from('leaderboard_city_view')
      .select()
      .limit(50);
});

/// Classement par terrain (top 50 victoires) — vue `leaderboard_court_view`.
final courtLeaderboardProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return await ref
      .watch(supabaseClientProvider)
      .from('leaderboard_court_view')
      .select()
      .order('wins_on_court', ascending: false)
      .limit(50);
});

// --- Écran principal ---

/// Écran avec bascule ville / terrain et liste des meilleurs joueurs.
class LeaderboardPage extends ConsumerStatefulWidget {
  const LeaderboardPage({super.key});

  @override
  ConsumerState<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends ConsumerState<LeaderboardPage> {
  /// `true` = classement par ville (Elo) ; `false` = par terrain (victoires).
  bool _byCity = true;

  @override
  Widget build(BuildContext context) {
    // Bascule dynamique entre les deux FutureProvider
    final leaderboard = ref.watch(
      _byCity ? cityLeaderboardProvider : courtLeaderboardProvider,
    );
    return AppPageScaffold(
      title: 'Classement',
      subtitle: 'Les meilleurs joueurs par ville ou par terrain.',
      body: leaderboard.when(
        data: (rows) {
          if (rows.isEmpty) {
            return const AppEmptyState(
              icon: Icons.leaderboard_outlined,
              message: 'Pas encore de classement.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // --- Sélecteur de mode classement ---
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(value: true, label: Text('Par ville')),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Par terrain'),
                    ),
                  ],
                  selected: {_byCity},
                  onSelectionChanged: (selection) {
                    setState(() => _byCity = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 16),
              // --- Liste des entrées classées ---
              ...List.generate(rows.length, (index) {
                final row = rows[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index < rows.length - 1 ? 10 : 0,
                  ),
                  child: _LeaderboardEntryCard(
                    position: index + 1,
                    pseudo: row['pseudo'] as String,
                    subtitle: _byCity
                        ? 'Ville: ${row['city']}'
                        : 'Terrain: ${row['court_name']}',
                    statLabel: _byCity
                        ? 'Elo ${row['elo']}'
                        : 'W ${row['wins_on_court']}',
                    rank: row['rank']?.toString() ?? 'Argent',
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const AppLoadingView(),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          message: 'Erreur classement: $error',
        ),
      ),
    );
  }
}

// --- Carte d'entrée ---

/// Carte d'une ligne du classement : rang, avatar, pseudo, stat et badge rang.
class _LeaderboardEntryCard extends StatelessWidget {
  const _LeaderboardEntryCard({
    required this.position,
    required this.pseudo,
    required this.subtitle,
    required this.statLabel,
    required this.rank,
  });

  /// Position dans le classement (1 = premier).
  final int position;
  /// Pseudo du joueur.
  final String pseudo;
  /// Sous-titre contextuel (ville ou nom du terrain).
  final String subtitle;
  /// Statistique affichée à droite (Elo ou victoires).
  final String statLabel;
  /// Rang métier (Argent, Or, Diamant, Elite…).
  final String rank;

  @override
  Widget build(BuildContext context) {
    // Top 3 : couleur dorée pour le badge de position
    final isTop = position <= 3;
    final positionColor = isTop
        ? const Color(0xFFD4A017)
        : Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _PositionBadge(position: position, color: positionColor),
            const SizedBox(width: 12),
            PlayerAvatar(pseudo: pseudo, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pseudo,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Colonne droite : stat numérique + icône de rang
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statLabel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                ),
                const SizedBox(height: 8),
                RankIcon(rank: rank, size: 96),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// --- Badge de position ---

/// Badge circulaire affichant le rang (#1, #2, …).
class _PositionBadge extends StatelessWidget {
  const _PositionBadge({required this.position, required this.color});

  /// Numéro de position dans le classement.
  final int position;
  /// Couleur du texte et du fond (doré pour le podium).
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      child: CircleAvatar(
        radius: 20,
        backgroundColor: color.withValues(alpha: 0.15),
        child: Text(
          '#$position',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

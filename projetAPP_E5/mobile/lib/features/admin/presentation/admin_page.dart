// ---------------------------------------------------------------------------
// Panneau administrateur : KPIs et statistiques globales.
// Accessible uniquement aux utilisateurs avec le rôle admin (RPC).
// Deux étapes : vérification isAdminProvider puis chargement des stats.
// ---------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_page_scaffold.dart';
import '../../../shared/widgets/rank_badge.dart';
import '../data/admin_repository.dart';

/// Vérifie les droits admin puis affiche le tableau de bord.
class AdminPage extends ConsumerWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Providers : droits puis données ---
    final isAdmin = ref.watch(isAdminProvider);
    final stats = ref.watch(adminDashboardStatsProvider);

    return AppPageScaffold(
      title: 'Panneau admin',
      subtitle: 'Statistiques globales BB-Rank',
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () {
            // Force le rechargement des deux futures.
            ref.invalidate(isAdminProvider);
            ref.invalidate(adminDashboardStatsProvider);
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: isAdmin.when(
        data: (allowed) {
          // --- Contrôle d'accès ---
          if (!allowed) {
            return AppEmptyState(
              icon: Icons.lock_outline,
              message: 'Acces reserve aux administrateurs.',
            );
          }
          // --- Affichage des statistiques ---
          return stats.when(
            data: (data) => _AdminDashboard(stats: data),
            loading: () => const AppLoadingView(),
            error: (error, _) => AppEmptyState(
              icon: Icons.error_outline,
              message: 'Erreur stats: $error',
            ),
          );
        },
        loading: () => const AppLoadingView(),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          message: 'Erreur: $error',
        ),
      ),
    );
  }
}

/// Contenu du tableau de bord : cartes KPI, rangs et terrains actifs.
class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard({required this.stats});

  final AdminDashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // --- Grille d'indicateurs clés ---
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiCard(
              label: 'Joueurs Totaux',
              value: '${stats.playersCount}',
              icon: Icons.people_outline,
            ),
            _KpiCard(
              label: 'Equipes Totales',
              value: '${stats.teamsActiveCount}',
              icon: Icons.groups_outlined,
            ),
            _KpiCard(
              label: 'Terrains Disponibles',
              value: '${stats.courtsActiveCount}',
              icon: Icons.sports_basketball_outlined,
            ),
            _KpiCard(
              label: 'Files en attente',
              value: '${stats.queuesWaitingCount}',
              icon: Icons.hourglass_empty,
            ),
            _KpiCard(
              label: 'Matchs valides',
              value: '${stats.matchesValidated}',
              icon: Icons.check_circle_outline,
            ),
            _KpiCard(
              label: 'Matchs en cours',
              value: '${stats.matchesInProgress}',
              icon: Icons.play_circle_outline,
            ),
            _KpiCard(
              label: 'Matchs (semaine)',
              value: '${stats.matchesThisWeek}',
              icon: Icons.calendar_today_outlined,
            ),
            _KpiCard(
              label: 'Elo moyen',
              value: '${stats.avgElo}',
              icon: Icons.trending_up,
            ),
          ],
        ),
        const SizedBox(height: 20),
        // --- Répartition des joueurs par rang ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Repartition des rangs',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                if (stats.rankDistribution.isEmpty)
                  const Text('Aucun joueur inscrit.')
                else
                  ...stats.rankDistribution.map((item) {
                    final total = stats.playersCount;
                    // Pourcentage pour la barre de progression.
                    final ratio = total == 0 ? 0.0 : item.count / total;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              RankIcon(rank: item.rank, size: 36),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${item.count} joueur(s)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                '${(ratio * 100).round()}%',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              backgroundColor: const Color(0xFFE8ECF4),
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // --- Classement des terrains les plus utilisés ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terrains les plus actifs',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (stats.topCourts.isEmpty)
                  const Text('Aucun match valide pour le moment.')
                else
                  ...stats.topCourts.map(
                    (court) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(
                        court.courtName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: Text(
                        '${court.matchesCount} match(s)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // --- Total historique des matchs ---
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: const Text('Total matchs enregistres'),
            trailing: Text(
              '${stats.matchesTotal}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Carte compacte affichant un indicateur chiffré.
class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Icône et valeur ---
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 10),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

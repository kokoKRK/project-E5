// ---------------------------------------------------------------------------
// Données et providers du panneau administrateur.
// Vérifie les droits admin (RPC) et charge les statistiques globales.
// Couche data uniquement : pas de widgets ; consommée par AdminPage.
// ---------------------------------------------------------------------------

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/data/auth_repository.dart';

/// Indique si l'utilisateur connecté a le rôle administrateur (RPC serveur).
final isAdminProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return false;
  final result = await ref
      .watch(supabaseClientProvider)
      .rpc('is_current_user_admin');
  return result == true;
});

/// Statistiques du tableau de bord ; refusé si l'utilisateur n'est pas admin.
final adminDashboardStatsProvider =
    FutureProvider<AdminDashboardStats>((ref) async {
  final isAdmin = await ref.watch(isAdminProvider.future);
  if (!isAdmin) {
    throw Exception('Acces admin refuse');
  }
  final raw = await ref
      .watch(supabaseClientProvider)
      .rpc('get_admin_dashboard_stats');
  return AdminDashboardStats.fromJson(Map<String, dynamic>.from(raw as Map));
});

/// Agrégat des indicateurs affichés sur le panneau admin.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.playersCount,
    required this.teamsActiveCount,
    required this.courtsActiveCount,
    required this.queuesWaitingCount,
    required this.matchesTotal,
    required this.matchesValidated,
    required this.matchesInProgress,
    required this.matchesThisWeek,
    required this.avgElo,
    required this.rankDistribution,
    required this.topCourts,
  });

  /// Nombre total de joueurs inscrits.
  final int playersCount;
  /// Équipes actives (non dissoutes).
  final int teamsActiveCount;
  /// Terrains disponibles sur la plateforme.
  final int courtsActiveCount;
  /// Joueurs en file d'attente (tous terrains).
  final int queuesWaitingCount;
  /// Historique complet des matchs enregistrés.
  final int matchesTotal;
  final int matchesValidated;
  final int matchesInProgress;
  /// Matchs joués sur les 7 derniers jours.
  final int matchesThisWeek;
  /// Elo moyen de la base joueurs.
  final int avgElo;
  /// Répartition par rang (Argent, Or, …).
  final List<RankDistributionItem> rankDistribution;
  /// Top terrains par nombre de matchs validés.
  final List<TopCourtItem> topCourts;

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    return AdminDashboardStats(
      playersCount: json['players_count'] as int? ?? 0,
      teamsActiveCount: json['teams_active_count'] as int? ?? 0,
      courtsActiveCount: json['courts_active_count'] as int? ?? 0,
      queuesWaitingCount: json['queues_waiting_count'] as int? ?? 0,
      matchesTotal: json['matches_total'] as int? ?? 0,
      matchesValidated: json['matches_validated'] as int? ?? 0,
      matchesInProgress: json['matches_in_progress'] as int? ?? 0,
      matchesThisWeek: json['matches_this_week'] as int? ?? 0,
      avgElo: json['avg_elo'] as int? ?? 0,
      rankDistribution: (json['rank_distribution'] as List<dynamic>? ?? [])
          .map((e) => RankDistributionItem.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList(growable: false),
      topCourts: (json['top_courts'] as List<dynamic>? ?? [])
          .map((e) => TopCourtItem.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList(growable: false),
    );
  }
}

/// Nombre de joueurs par rang (Argent, Or, etc.).
class RankDistributionItem {
  const RankDistributionItem({required this.rank, required this.count});

  final String rank;
  final int count;

  factory RankDistributionItem.fromJson(Map<String, dynamic> json) {
    return RankDistributionItem(
      rank: json['rank'] as String? ?? 'Argent',
      count: json['count'] as int? ?? 0,
    );
  }
}

/// Terrain classé par nombre de matchs joués.
class TopCourtItem {
  const TopCourtItem({required this.courtName, required this.matchesCount});

  final String courtName;
  final int matchesCount;

  factory TopCourtItem.fromJson(Map<String, dynamic> json) {
    return TopCourtItem(
      courtName: json['court_name'] as String? ?? 'Terrain',
      matchesCount: json['matches_count'] as int? ?? 0,
    );
  }
}

// Tests unitaires — parsing des KPI du panneau admin.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/admin/data/admin_repository.dart';

void main() {
  test('AdminDashboardStats.fromJson parse les KPI', () {
    final stats = AdminDashboardStats.fromJson({
      'players_count': 12,
      'teams_active_count': 4,
      'courts_active_count': 3,
      'queues_waiting_count': 2,
      'matches_total': 20,
      'matches_validated': 15,
      'matches_in_progress': 1,
      'matches_this_week': 5,
      'avg_elo': 105,
      'rank_distribution': [
        {'rank': 'Argent', 'count': 8},
        {'rank': 'Or', 'count': 4},
      ],
      'top_courts': [
        {'court_name': 'Terrain A', 'matches_count': 10},
      ],
    });

    expect(stats.playersCount, 12);
    expect(stats.matchesValidated, 15);
    expect(stats.rankDistribution, hasLength(2));
    expect(stats.topCourts.first.courtName, 'Terrain A');
  });
}

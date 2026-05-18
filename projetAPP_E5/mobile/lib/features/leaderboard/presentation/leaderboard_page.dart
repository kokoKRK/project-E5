import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final cityLeaderboardProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return await ref
      .watch(supabaseClientProvider)
      .from('leaderboard_city_view')
      .select()
      .limit(50);
});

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

class LeaderboardPage extends ConsumerStatefulWidget {
  const LeaderboardPage({super.key});

  @override
  ConsumerState<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends ConsumerState<LeaderboardPage> {
  bool _byCity = true;

  @override
  Widget build(BuildContext context) {
    final leaderboard = ref.watch(
      _byCity ? cityLeaderboardProvider : courtLeaderboardProvider,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Classement')),
      body: leaderboard.when(
        data: (rows) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(value: true, label: Text('Par ville')),
                  ButtonSegment<bool>(value: false, label: Text('Par terrain')),
                ],
                selected: {_byCity},
                onSelectionChanged: (selection) {
                  setState(() => _byCity = selection.first);
                },
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final row = rows[index];
                  final rankColor = index < 3
                      ? Colors.amber.shade700
                      : Theme.of(context).colorScheme.primary;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: rankColor.withValues(alpha: 0.18),
                        child: Text(
                          '#${index + 1}',
                          style: TextStyle(
                            color: rankColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        row['pseudo'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        _byCity
                            ? 'Ville: ${row['city']}'
                            : 'Terrain: ${row['court_name']}',
                      ),
                      trailing: Text(
                        _byCity
                            ? 'Elo ${row['elo']}'
                            : 'W ${row['wins_on_court']}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erreur classement: $error')),
      ),
    );
  }
}

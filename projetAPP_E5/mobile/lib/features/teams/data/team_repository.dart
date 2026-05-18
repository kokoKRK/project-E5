import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

// Règles équipe / effectif : déléguées à GameRules (testées en test/unit/).
import '../../../core/domain/game_rules.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository(ref.watch(supabaseClientProvider));
});

final myTeamsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(teamRepositoryProvider).fetchMyTeams();
});

class PlayerOption {
  const PlayerOption({
    required this.id,
    required this.pseudo,
    required this.rank,
    required this.elo,
  });

  final String id;
  final String pseudo;
  final String rank;
  final int elo;

  factory PlayerOption.fromJson(Map<String, dynamic> json) => PlayerOption(
    id: json['id'] as String,
    pseudo: json['pseudo'] as String,
    rank: (json['rank'] as String?) ?? 'Argent',
    elo: (json['elo'] as num?)?.toInt() ?? 0,
  );
}

class TeamRepository {
  TeamRepository(this._client);

  final SupabaseClient _client;
  final Uuid _uuid = const Uuid();

  String? get currentUserId => _client.auth.currentUser?.id;

  int requiredPlayersForMode(String mode) => GameRules.requiredPlayersForMode(mode);

  Future<PlayerOption?> fetchCurrentPlayer() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    final rows = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) return null;
    return PlayerOption.fromJson(rows.first);
  }

  Future<List<PlayerOption>> searchPlayers(String query) async {
    final trimmed = query.trim();
    if (!GameRules.canSearchPlayers(trimmed)) return [];
    final rows = await _client
        .from('profiles')
        .select('id,pseudo,rank,elo')
        .ilike('pseudo', '%$trimmed%')
        .limit(8);
    return rows.map(PlayerOption.fromJson).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> fetchMyTeams() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];
    final rows = await _client
        .from('team_members')
        .select(
          'team_id, teams!inner(id,name,mode,captain_id,is_active,wins,matches_played,win_streak,best_streak)',
        )
        .eq('player_id', userId);

    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      final team = row['teams'] as Map<String, dynamic>;
      final isActive = (team['is_active'] as bool?) ?? true;
      if (!isActive) {
        continue;
      }
      final teamId = row['team_id'] as String;
      final members = await _client
          .from('team_members')
          .select('player_id')
          .eq('team_id', teamId);
      final eloRows = await _client
          .from('team_elo_view')
          .select('team_elo_avg')
          .eq('team_id', teamId)
          .limit(1);
      result.add({
        ...team,
        'team_id': teamId,
        'members_count': members.length,
        'team_elo_avg': eloRows.isEmpty ? 0 : eloRows.first['team_elo_avg'],
      });
    }
    return result;
  }

  Future<void> createTeam({
    required String name,
    required String mode,
    required List<String> memberIds,
  }) async {
    final captainId = _client.auth.currentUser?.id;
    if (captainId == null) throw Exception('Utilisateur non connecte.');
    if (!GameRules.isNonEmptyTeamName(name)) {
      throw Exception('Le nom de l equipe est obligatoire.');
    }
    final normalizedMembers = {...memberIds, captainId}.toList(growable: false)
      ..sort();
    final expected = requiredPlayersForMode(mode);
    if (normalizedMembers.length != expected) {
      throw Exception('Le mode $mode exige exactement $expected joueur(s).');
    }

    final teamId = _uuid.v4();
    await _client.from('teams').insert({
      'id': teamId,
      'name': name.trim(),
      'mode': mode,
      'captain_id': captainId,
      'composition_hash': normalizedMembers.join('|'),
    });
    await _client
        .from('team_members')
        .insert(
          normalizedMembers
              .map((id) => {'team_id': teamId, 'player_id': id})
              .toList(growable: false),
        );
  }

  Future<void> deleteTeam(String teamId) async {
    await _client.rpc('delete_team_safe', params: {'p_team_id': teamId});
  }

  Future<List<PlayerOption>> fetchTeamMembers(String teamId) async {
    final rows = await _client
        .from('team_members')
        .select('profiles!inner(id,pseudo,rank,elo)')
        .eq('team_id', teamId);
    return rows
        .map((row) => PlayerOption.fromJson(row['profiles'] as Map<String, dynamic>))
        .toList(growable: false);
  }
}

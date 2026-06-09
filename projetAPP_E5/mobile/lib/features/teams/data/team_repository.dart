// ---------------------------------------------------------------------------

// Dépôt équipes — communication Flutter ↔ Supabase (tables teams, team_members).

// ---------------------------------------------------------------------------

// Responsabilités : recherche joueurs, création équipe avec effectif validé,

// liste des équipes du joueur, suppression (RPC), détail membres.

// Les règles d'effectif passent par GameRules (miroir du cahier des charges).

// ---------------------------------------------------------------------------



import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:uuid/uuid.dart';



import '../../../core/domain/game_rules.dart';

import '../../../core/supabase/supabase_client_provider.dart';



/// Instance unique injectée dans les pages via ref.read/watch.

final teamRepositoryProvider = Provider<TeamRepository>((ref) {

  return TeamRepository(ref.watch(supabaseClientProvider));

});



/// Provider async : toutes les équipes actives où le joueur est membre.

final myTeamsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {

  return ref.watch(teamRepositoryProvider).fetchMyTeams();

});



/// Modèle léger pour afficher un joueur dans la recherche / détail équipe.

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



  /// Parse une ligne profiles ou une jointure profiles!inner.

  factory PlayerOption.fromJson(Map<String, dynamic> json) => PlayerOption(

    id: json['id'] as String,

    pseudo: json['pseudo'] as String,

    rank: (json['rank'] as String?) ?? 'Argent',

    elo: (json['elo'] as num?)?.toInt() ?? 0,

  );

}



/// Accès données équipes côté Supabase.

class TeamRepository {

  TeamRepository(this._client);



  final SupabaseClient _client;

  final Uuid _uuid = const Uuid(); // Génère l'UUID de la nouvelle équipe



  /// ID du joueur connecté (null si déconnecté).

  String? get currentUserId => _client.auth.currentUser?.id;



  /// Délègue à GameRules : 1v1→1, 3v3→3, etc.

  int requiredPlayersForMode(String mode) => GameRules.requiredPlayersForMode(mode);



  /// Récupère le profil du joueur connecté (pour pré-remplir le capitaine).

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



  /// Recherche ILIKE sur pseudo (max 8 résultats). Min 2 caractères (GameRules).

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



  /// Équipes où le joueur est membre + stats (elo moyen via vue team_elo_view).

  Future<List<Map<String, dynamic>>> fetchMyTeams() async {

    final userId = _client.auth.currentUser?.id;

    if (userId == null) return [];



    // Jointure team_members → teams pour les métadonnées équipe.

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

      // Ignore les équipes soft-deleted.

      if (!isActive) {

        continue;

      }

      final teamId = row['team_id'] as String;



      // Compte les membres pour l'affichage.

      final members = await _client

          .from('team_members')

          .select('player_id')

          .eq('team_id', teamId);



      // Elo moyen calculé côté SQL (vue).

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



  /// Crée teams + team_members. composition_hash évite les doublons de roster.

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



    // Capitaine toujours inclus ; IDs triés pour un hash stable.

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

      // Clé anti-doublon : même roster + mode = une seule équipe.

      'composition_hash': normalizedMembers.join('|'),

    });



    // Une ligne team_members par joueur.

    await _client

        .from('team_members')

        .insert(

          normalizedMembers

              .map((id) => {'team_id': teamId, 'player_id': id})

              .toList(growable: false),

        );

  }



  /// Suppression sécurisée : vérifie capitaine + pas en file/match (RPC SQL).

  Future<void> deleteTeam(String teamId) async {

    await _client.rpc('delete_team_safe', params: {'p_team_id': teamId});

  }



  /// Liste des membres avec pseudo, rang, Elo (jointure profiles).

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



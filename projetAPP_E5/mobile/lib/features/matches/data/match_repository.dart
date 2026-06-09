// ---------------------------------------------------------------------------
// Actions sur les matchs : readiness et validation de score.
//
// Ce dépôt ne lit pas les matchs en direct : l'affichage live est dans
// CourtDetailPage via courtLiveProvider (vue Supabase + Realtime).
// Ici, uniquement les mutations joueur déclenchées par des boutons UI.
//
// RPC côté serveur (migrations Supabase) :
//   set_team_ready         → les deux capitaines confirment → statut in_progress
//   submit_match_validation → double validation score → Elo + stats
// ---------------------------------------------------------------------------

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

// --- Provider Riverpod ---

/// Provider du dépôt matchs (actions sur match en cours).
final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MatchRepository(ref.watch(supabaseClientProvider));
});

// --- Dépôt Supabase ---

/// Dépôt des actions joueur sur les matchs en cours (ready + validation).
class MatchRepository {
  MatchRepository(this._client);

  /// Client Supabase pour les fonctions RPC match.
  final SupabaseClient _client;

  /// Confirme que l'équipe du capitaine est prête à démarrer le match.
  ///
  /// Appelé depuis [CourtDetailPage] quand le statut RPC est `ready`.
  /// Le serveur enregistre team_a_ready / team_b_ready ; quand les deux sont
  /// true, le match passe en `in_progress` et le timer minimal démarre.
  Future<void> setTeamReady(String matchId) async {
    await _client.rpc('set_team_ready', params: {'p_match_id': matchId});
  }

  /// Envoie le score et le résultat (victoire / défaite) en fin de match.
  ///
  /// [result] attendu : `'win'` ou `'loss'` (côté équipe du capitaine connecté).
  /// La RPC exige que les deux capitaines valident avec des scores cohérents
  /// avant de clôturer le match et recalculer l'Elo.
  Future<void> submitValidation({
    required String matchId,
    required int score,
    required String result,
  }) async {
    await _client.rpc(
      'submit_match_validation',
      params: {'p_match_id': matchId, 'p_score': score, 'p_result': result},
    );
  }
}

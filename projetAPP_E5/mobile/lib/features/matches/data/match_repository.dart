import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MatchRepository(ref.watch(supabaseClientProvider));
});

class MatchRepository {
  MatchRepository(this._client);
  final SupabaseClient _client;

  Future<void> setTeamReady(String matchId) async {
    await _client.rpc('set_team_ready', params: {'p_match_id': matchId});
  }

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

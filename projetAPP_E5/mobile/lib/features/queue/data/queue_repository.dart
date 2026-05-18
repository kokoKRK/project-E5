import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Contrôle 100 m avant RPC join_court_queue (GameRules + Geolocator).
import '../../../core/domain/game_rules.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  return QueueRepository(ref.watch(supabaseClientProvider));
});

class QueueRepository {
  QueueRepository(this._client);

  final SupabaseClient _client;

  Future<void> joinQueue({
    required String courtId,
    required String teamId,
    required double courtLat,
    required double courtLng,
  }) async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
    final pos = await Geolocator.getCurrentPosition();
    final distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      courtLat,
      courtLng,
    );
    if (!GameRules.isWithinJoinRadius(distance)) {
      throw Exception('Tu dois etre a moins de 100m du terrain.');
    }

    await _client.rpc(
      'join_court_queue',
      params: {
        'p_court_id': courtId,
        'p_team_id': teamId,
        'p_user_lat': pos.latitude,
        'p_user_lng': pos.longitude,
      },
    );
  }

  Future<void> leaveQueue({
    required String courtId,
    required String teamId,
  }) async {
    await _client.rpc(
      'leave_court_queue',
      params: {'p_court_id': courtId, 'p_team_id': teamId},
    );
  }
}

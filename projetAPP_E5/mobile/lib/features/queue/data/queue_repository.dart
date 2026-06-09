// ---------------------------------------------------------------------------
// File d'attente terrain : rejoindre / quitter avec contrôle géoloc.
//
// Règle métier BB-Rank : impossible de rejoindre une file sans être à < 100 m
// du terrain (anti-triche basique). La vérification est faite :
//   1. Ici côté client (UX immédiate, message d'erreur clair).
//   2. Dans la RPC join_court_queue côté serveur (sécurité réelle).
//
// Dépendances : geolocator pour GPS, GameRules pour le rayon autorisé.
// ---------------------------------------------------------------------------

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/game_rules.dart';
import '../../../core/supabase/supabase_client_provider.dart';

// --- Provider Riverpod ---

/// Provider du dépôt file d'attente (lié au client Supabase).
final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  return QueueRepository(ref.watch(supabaseClientProvider));
});

// --- Dépôt Supabase ---

/// Dépôt Supabase pour rejoindre ou quitter la file d'un terrain.
class QueueRepository {
  QueueRepository(this._client);

  /// Client Supabase pour les appels RPC `join_court_queue` / `leave_court_queue`.
  final SupabaseClient _client;

  /// Rejoint la file si le joueur est à moins de 100 m du terrain.
  /// Lance une [Exception] si la géoloc est refusée ou trop éloignée.
  Future<void> joinQueue({
    required String courtId,
    required String teamId,
    required double courtLat,
    required double courtLng,
  }) async {
    // --- Étape 1 : permission + position GPS actuelle ---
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

    // --- Étape 2 : filtre client (évite un aller-retour réseau inutile) ---
    // Rayon défini dans GameRules.joinRadiusMeters (100 m par défaut).
    if (!GameRules.isWithinJoinRadius(distance)) {
      throw Exception('Tu dois etre a moins de 100m du terrain.');
    }

    // --- Étape 3 : RPC serveur (distance, mode équipe, une seule file active) ---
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

  /// Retire l'équipe de la file du terrain.
  ///
  /// Pas de contrôle géoloc à la sortie : le joueur peut quitter la file
  /// à distance (ex. erreur de sélection d'équipe).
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

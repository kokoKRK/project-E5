// Accès aux terrains et à l'état live (file, match en cours).
// Couche data : requêtes Supabase + providers Riverpod pour l'UI.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

// --- Providers Riverpod ---

/// Provider du dépôt terrains (singleton par session Supabase).
final courtRepositoryProvider = Provider<CourtRepository>((ref) {
  return CourtRepository(ref.watch(supabaseClientProvider));
});

/// Liste des terrains actifs, rafraîchie à chaque invalidation.
final courtsProvider = FutureProvider<List<Court>>((ref) async {
  return ref.watch(courtRepositoryProvider).fetchCourts();
});

/// État live d'un terrain (file + match) — paramétré par [courtId].
final courtLiveProvider = FutureProvider.family<Map<String, dynamic>, String>((
  ref,
  courtId,
) async {
  return ref.watch(courtRepositoryProvider).fetchCourtLive(courtId);
});

// --- Modèle domaine ---

/// Représentation d'un terrain de basket côté client.
class Court {
  const Court({
    required this.id,
    required this.name,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    required this.address,
    required this.description,
  });

  /// Identifiant UUID Supabase.
  final String id;
  /// Nom affiché sur la carte et dans l'app bar.
  final String name;
  /// Ville pour le filtrage / classement.
  final String city;
  /// Latitude WGS84 (contrôle géoloc file d'attente).
  final double latitude;
  /// Longitude WGS84 (contrôle géoloc file d'attente).
  final double longitude;
  /// URL publique de l'image de couverture (peut être vide).
  final String imageUrl;
  /// Adresse postale affichée sur la fiche terrain.
  final String address;
  /// Description libre du lieu (équipements, horaires…).
  final String description;

  /// Désérialise une ligne de la table `courts`.
  factory Court.fromJson(Map<String, dynamic> json) => Court(
    id: json['id'] as String,
    name: json['name'] as String,
    city: json['city'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    imageUrl: (json['image_url'] as String?) ?? '',
    address: (json['address'] as String?) ?? '',
    description: (json['description'] as String?) ?? '',
  );
}

// --- Dépôt Supabase ---

/// Dépôt Supabase pour les terrains et leur état temps réel.
class CourtRepository {
  CourtRepository(this._client);

  /// Client Supabase injecté via Riverpod.
  final SupabaseClient _client;

  /// Récupère les terrains actifs triés par nom.
  Future<List<Court>> fetchCourts() async {
    final rows = await _client
        .from('courts')
        .select()
        .eq('is_active', true) // masque les terrains désactivés côté admin
        .order('name');
    return rows.map(Court.fromJson).toList(growable: false);
  }

  /// État live d'un terrain via la vue SQL `court_live_view`.
  /// Retourne un fallback vide si le terrain n'a pas encore d'activité.
  Future<Map<String, dynamic>> fetchCourtLive(String courtId) async {
    final rows = await _client
        .from('court_live_view')
        .select()
        .eq('court_id', courtId)
        .limit(1);
    if (rows.isEmpty) {
      // Structure minimale pour que l'UI puisse s'afficher sans erreur
      return {'court_id': courtId, 'current_match': null, 'queue': <dynamic>[]};
    }
    return rows.first;
  }
}

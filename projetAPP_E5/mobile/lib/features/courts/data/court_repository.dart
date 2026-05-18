import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final courtRepositoryProvider = Provider<CourtRepository>((ref) {
  return CourtRepository(ref.watch(supabaseClientProvider));
});

final courtsProvider = FutureProvider<List<Court>>((ref) async {
  return ref.watch(courtRepositoryProvider).fetchCourts();
});

final courtLiveProvider = FutureProvider.family<Map<String, dynamic>, String>((
  ref,
  courtId,
) async {
  return ref.watch(courtRepositoryProvider).fetchCourtLive(courtId);
});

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

  final String id;
  final String name;
  final String city;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final String address;
  final String description;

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

class CourtRepository {
  CourtRepository(this._client);

  final SupabaseClient _client;

  Future<List<Court>> fetchCourts() async {
    final rows = await _client
        .from('courts')
        .select()
        .eq('is_active', true)
        .order('name');
    return rows.map(Court.fromJson).toList(growable: false);
  }

  Future<Map<String, dynamic>> fetchCourtLive(String courtId) async {
    final rows = await _client
        .from('court_live_view')
        .select()
        .eq('court_id', courtId)
        .limit(1);
    if (rows.isEmpty) {
      return {'court_id': courtId, 'current_match': null, 'queue': <dynamic>[]};
    }
    return rows.first;
  }
}

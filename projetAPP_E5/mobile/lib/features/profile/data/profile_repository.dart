// Lecture profil et gestion de l'avatar (Storage + table profiles).
// Upload binaire Supabase Storage, mise à jour de avatar_url avec cache-bust.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/data/auth_repository.dart';

// --- Provider Riverpod ---

/// Provider du dépôt profil (avatar + accès table profiles).
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

// --- Dépôt profil / avatar ---

/// Dépôt Supabase pour l'upload et la suppression de l'avatar joueur.
class ProfileRepository {
  ProfileRepository(this._client);

  /// Client Supabase (auth + storage + table profiles).
  final SupabaseClient _client;
  /// Nom du bucket Storage dédié aux avatars.
  static const _bucket = 'avatars';
  /// Taille maximale acceptée pour un upload (5 Mo).
  static const _maxBytes = 5 * 1024 * 1024;

  /// UUID de l'utilisateur connecté, ou null si déconnecté.
  String? get _userId => _client.auth.currentUser?.id;

  /// Envoie l'image dans le bucket et met à jour `avatar_url` en base.
  /// Retourne l'URL publique avec paramètre de cache-bust (`?v=timestamp`).
  Future<String> uploadAvatar(XFile file) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('Utilisateur non connecte.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      throw Exception('Image trop lourde (max 5 Mo).');
    }

    final mime = file.mimeType ?? 'image/jpeg';
    final extension = _extensionForMime(mime, file.name);
    // Chemin déterministe : un seul avatar par utilisateur (upsert)
    final path = '$userId/avatar.$extension';

    await _client.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: mime,
          ),
        );

    final publicUrl =
        _client.storage.from(_bucket).getPublicUrl(path);
    // Force le rechargement côté Image.network après mise à jour
    final cacheBustedUrl =
        '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';

    await _client.from('profiles').update({
      'avatar_url': cacheBustedUrl,
    }).eq('id', userId);

    return cacheBustedUrl;
  }

  /// Supprime les fichiers avatar du bucket et vide `avatar_url` en base.
  Future<void> removeAvatar() async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('Utilisateur non connecte.');
    }

    // Liste tous les fichiers du dossier utilisateur et supprime les avatar.*
    final files = await _client.storage.from(_bucket).list(path: userId);
    for (final item in files) {
      if (item.name.startsWith('avatar.')) {
        await _client.storage.from(_bucket).remove(['$userId/${item.name}']);
      }
    }

    await _client.from('profiles').update({
      'avatar_url': null,
    }).eq('id', userId);
  }

  /// Déduit l'extension fichier à partir du MIME ou du nom de fichier.
  String _extensionForMime(String mime, String fileName) {
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    if (mime.contains('gif')) return 'gif';
    final dot = fileName.lastIndexOf('.');
    if (dot != -1) {
      final ext = fileName.substring(dot + 1).toLowerCase();
      if (ext == 'png' || ext == 'webp' || ext == 'jpg' || ext == 'jpeg') {
        return ext == 'jpeg' ? 'jpg' : ext;
      }
    }
    return 'jpg';
  }
}

// --- Provider profil complet ---

/// Charge le profil du joueur connecté ; crée une ligne par défaut si absente.
final profileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return null;
  final client = ref.watch(supabaseClientProvider);
  var rows = await client.from('profiles').select().eq('id', user.id).limit(1);
  if (rows.isNotEmpty) {
    return rows.first;
  }

  // Première connexion : initialise le profil avec des valeurs par défaut
  final metadata = user.userMetadata ?? <String, dynamic>{};
  final pseudoFromMeta = metadata['pseudo']?.toString().trim();
  final pseudo = (pseudoFromMeta != null && pseudoFromMeta.isNotEmpty)
      ? pseudoFromMeta
      : (user.email?.split('@').first ?? 'Player');

  await client.from('profiles').upsert({
    'id': user.id,
    'pseudo': pseudo,
    'elo': 100,
    'rank': 'Argent',
    'wins': 0,
    'win_streak': 0,
    'best_streak': 0,
  });

  rows = await client.from('profiles').select().eq('id', user.id).limit(1);
  return rows.isEmpty ? null : rows.first;
});

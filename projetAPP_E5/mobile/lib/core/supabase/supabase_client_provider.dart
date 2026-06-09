// ---------------------------------------------------------------------------
// Accès partagé au client Supabase via Riverpod.
//
// Pourquoi un provider plutôt que Supabase.instance.client partout ?
//   1. Injection : les repositories reçoivent le client via ref.watch(...).
//   2. Tests : en widget/unit test, on peut overrideProvider avec un mock.
//   3. Cohérence : un seul point d'accès documenté dans l'architecture.
//
// Prérequis : Supabase.initialize() doit avoir été appelé dans main() avant
// le premier read de ce provider (sinon exception au runtime).
// ---------------------------------------------------------------------------
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Client Supabase initialisé dans [main] ; une instance singleton pour l'app.
///
/// Utilisé par tous les *Repository (auth, courts, teams, queue, match, etc.).
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  // Pas de ref.watch ici : le client ne change jamais après l'init.
  return Supabase.instance.client;
});

// ---------------------------------------------------------------------------
// Couche d'accès à l'authentification Supabase.
// Encapsule connexion, inscription, reset MDP, changement MDP et suppression.
// Les écrans auth consomment authRepositoryProvider ; la session via authSessionProvider.
// ---------------------------------------------------------------------------

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../../core/supabase/supabase_client_provider.dart';

/// Fournit une instance unique de [AuthRepository] (injecte le client Supabase).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

/// Flux réactif des changements de session (connecté / déconnecté / recovery).
final authSessionProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).onAuthStateChanged;
});

/// Opérations d'authentification via le client Supabase.
class AuthRepository {
  AuthRepository(this._client);

  /// Client Supabase partagé (auth + rpc).
  final SupabaseClient _client;

  /// Stream écouté par AuthGatePage pour rediriger selon la session.
  Stream<AuthState> get onAuthStateChanged => _client.auth.onAuthStateChange;

  /// Utilisateur courant (null si déconnecté ou lien recovery expiré).
  User? get currentUser => _client.auth.currentUser;

  /// Connexion email / mot de passe.
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Inscription avec pseudo stocké dans les métadonnées utilisateur (user_metadata).
  Future<void> signUp({
    required String email,
    required String password,
    required String pseudo,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'pseudo': pseudo.trim()},
    );

    if (response.user == null) {
      throw Exception('Echec de la creation du compte.');
    }

    // Confirmation email activée : session null jusqu'au clic sur le lien.
    if (response.session == null) {
      throw Exception(
        'Compte cree. Verifie ton email pour activer le compte, puis connecte-toi.',
      );
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Envoie un email de réinitialisation avec redirection vers l'app (SITE_URL).
  Future<void> requestPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: Env.passwordResetRedirectTo,
    );
  }

  /// Met à jour le mot de passe après clic sur le lien de récupération.
  /// Nécessite une session recovery active (événement passwordRecovery).
  Future<void> updatePasswordAfterRecovery(String newPassword) async {
    if (_client.auth.currentUser == null) {
      throw Exception('Lien de reinitialisation invalide ou expire.');
    }
    final response = await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
    if (response.user == null) {
      throw Exception('Echec de la mise a jour du mot de passe.');
    }
  }

  /// Vérifie l'ancien mot de passe avant de le remplacer (écran profil).
  /// Ré-authentifie via signInWithPassword puis updateUser.
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_client.auth.currentUser == null) {
      throw Exception('Utilisateur non connecte.');
    }
    if (email.trim().isEmpty) {
      throw Exception('Email du compte introuvable.');
    }

    // Preuve de possession de l'ancien mot de passe.
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: currentPassword,
    );

    final response = await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
    if (response.user == null) {
      throw Exception('Echec de la mise a jour du mot de passe.');
    }
  }

  /// Supprime le compte et toutes les données associées (RPC serveur sécurisé).
  Future<void> deleteMyAccountAndData() async {
    await _client.rpc('delete_my_account_and_data');
  }
}

// ---------------------------------------------------------------------------
// Page de définition d'un nouveau mot de passe.
// Ouverte depuis le lien email Supabase (événement passwordRecovery).
// Affiche un message d'erreur si la session recovery est absente ou expirée.
// ---------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/auth_validation.dart';
import '../../../core/utils/auth_error_message.dart';
import '../../../shared/widgets/auth_page_layout.dart';
import '../data/auth_repository.dart';

/// Formulaire affiché uniquement si la session de récupération est valide.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Session recovery : créée au clic sur le lien email.
    final hasSession = ref.watch(authRepositoryProvider).currentUser != null;

    return AuthPageLayout(
      title: 'Nouveau mot de passe',
      subtitle: hasSession
          ? 'Choisis un mot de passe securise pour ton compte.'
          : 'Lien de reinitialisation',
      child: hasSession ? _buildForm(context) : _buildInvalidLink(context),
    );
  }

  /// Message affiché quand le lien de récupération est expiré ou invalide.
  Widget _buildInvalidLink(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Lien invalide ou expire. Demande un nouveau mail depuis la connexion.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => context.go('/sign-in'),
          child: const Text('Retour connexion'),
        ),
      ],
    );
  }

  /// Champs nouveau mot de passe et confirmation.
  Widget _buildForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // --- Saisie nouveau MDP ---
        TextField(
          controller: _password,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            labelText: 'Nouveau mot de passe',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirm,
          obscureText: _obscureConfirm,
          decoration: InputDecoration(
            labelText: 'Confirmer',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(
                _obscureConfirm ? Icons.visibility_off : Icons.visibility,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        // --- Enregistrement ---
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }

  /// Valide et enregistre le nouveau mot de passe (updateUser).
  Future<void> _submit() async {
    final error = AuthValidation.passwordChangeError(
      _password.text,
      _confirm.text,
    );
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .updatePasswordAfterRecovery(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mot de passe mis a jour.')),
      );
      context.go('/');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(formatAuthError(error))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

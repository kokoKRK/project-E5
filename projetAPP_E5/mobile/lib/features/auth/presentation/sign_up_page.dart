// ---------------------------------------------------------------------------
// Page d'inscription d'un nouveau joueur.
// Valide pseudo, email et mot de passe avant appel signUp Supabase.
// Gère le cas confirmation email (redirection vers connexion).
// ---------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/domain/auth_validation.dart';
import '../../../core/utils/auth_error_message.dart';
import '../../../shared/widgets/auth_page_layout.dart';
import '../data/auth_repository.dart';

/// Formulaire d'inscription avec validation côté client.
class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _pseudo = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _pseudo.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageLayout(
      showBack: true,
      title: 'Creer un compte joueur',
      subtitle: 'Pseudo, email et mot de passe (confirme).',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- Champs du formulaire ---
          TextField(
            controller: _pseudo,
            decoration: const InputDecoration(
              labelText: 'Pseudo',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              hintText: 'Au moins 8 caracteres',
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
            controller: _passwordConfirm,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: 'Confirmer le mot de passe',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // --- Soumission et lien connexion ---
          FilledButton(
            onPressed: _loading ? null : _signUp,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Creer mon compte'),
          ),
          TextButton(
            onPressed: () => context.go('/sign-in'),
            child: const Text('Deja un compte ? Se connecter'),
          ),
        ],
      ),
    );
  }

  /// Retourne un message d'erreur ou null si le formulaire est valide.
  String? _validateForm() {
    if (_pseudo.text.trim().isEmpty) {
      return 'Le pseudo est obligatoire.';
    }
    if (!AuthValidation.isValidEmail(_email.text)) {
      return 'Email invalide.';
    }
    return AuthValidation.passwordChangeError(
      _password.text,
      _passwordConfirm.text,
    );
  }

  /// Crée le compte puis redirige (ou vers connexion si email à confirmer).
  Future<void> _signUp() async {
    final error = _validateForm();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).signUp(
            email: _email.text.trim(),
            password: _password.text,
            pseudo: _pseudo.text.trim(),
          );
      if (!mounted) return;
      context.go('/');
    } catch (error) {
      if (!mounted) return;
      final message = formatAuthError(error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      // Compte créé mais email non confirmé → renvoyer vers connexion.
      if (message.contains('Verifie ton email')) {
        context.go('/sign-in');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

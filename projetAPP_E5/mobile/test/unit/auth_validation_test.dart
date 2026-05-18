// Tests unitaires — validation auth (AuthValidation)
// Couvre la zone danger du profil (changement MDP) et les contrôles email.

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/domain/auth_validation.dart';

void main() {
  group('AuthValidation.passwordChangeError', () {
    test('accepte un mot de passe valide et identique', () {
      // null = pas d'erreur, on peut appeler Supabase updatePassword.
      expect(
        AuthValidation.passwordChangeError('password1', 'password1'),
        isNull,
      );
    });

    test('refuse un mot de passe trop court', () {
      // Minimum 8 caractères demandé dans l'UI profil.
      expect(
        AuthValidation.passwordChangeError('abc', 'abc'),
        isNotNull,
      );
    });

    test('refuse une confirmation differente', () {
      // Les deux champs doivent être identiques (évite les fautes de saisie).
      expect(
        AuthValidation.passwordChangeError('password1', 'password2'),
        contains('correspondent pas'),
      );
    });
  });

  group('AuthValidation.isValidEmail', () {
    test('valide un email correct', () {
      expect(AuthValidation.isValidEmail('joueur@test.com'), isTrue);
    });

    test('refuse un email invalide', () {
      expect(AuthValidation.isValidEmail(''), isFalse);
      expect(AuthValidation.isValidEmail('pas-un-email'), isFalse);
      expect(AuthValidation.isValidEmail('@.com'), isFalse);
    });
  });
}

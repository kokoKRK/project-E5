// Test widget — écran de connexion
// Je vérifie que les libellés attendus sont bien affichés (maquette BB-Rank).
// Pas besoin de Supabase : on ne clique pas sur "Se connecter", juste le rendu UI.
// Commande : flutter test test/widget/sign_in_page_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/presentation/sign_in_page.dart';

void main() {
  testWidgets('SignInPage affiche le formulaire de connexion', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SignInPage()),
      ),
    );

    // Éléments visibles pour l'utilisateur / conformité maquette.
    expect(find.text('Bienvenue sur BB-Rank'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Mot de passe oublie ?'), findsOneWidget);
  });
}

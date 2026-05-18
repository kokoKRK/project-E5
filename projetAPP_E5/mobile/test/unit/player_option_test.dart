// Tests unitaires — modèle PlayerOption (réponse Supabase / profiles)
// Vérifie que le parsing JSON ne plante pas si le backend renvoie des champs manquants.

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/teams/data/team_repository.dart';

void main() {
  group('PlayerOption.fromJson', () {
    test('parse un profil complet', () {
      // Cas nominal : toutes les colonnes présentes (recherche joueurs, détail équipe).
      final player = PlayerOption.fromJson({
        'id': 'uuid-1',
        'pseudo': 'Korto',
        'rank': 'Or',
        'elo': 320,
      });

      expect(player.id, 'uuid-1');
      expect(player.pseudo, 'Korto');
      expect(player.rank, 'Or');
      expect(player.elo, 320);
    });

    test('applique des valeurs par defaut', () {
      // Défensif : si rank/elo absents, l'UI affiche quand même quelque chose.
      final player = PlayerOption.fromJson({
        'id': 'uuid-2',
        'pseudo': 'Test',
      });

      expect(player.rank, 'Argent');
      expect(player.elo, 0);
    });
  });
}

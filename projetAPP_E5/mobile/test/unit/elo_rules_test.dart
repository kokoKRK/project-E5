// Tests unitaires — système Elo (EloRules)
// Je vérifie les mêmes valeurs que dans supabase/tests/business_rules.sql
// pour montrer que le mobile et PostgreSQL utilisent la même logique.

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/domain/elo_rules.dart';

void main() {
  group('EloRules.computeRank', () {
    test('mappe les paliers comme le backend', () {
      // 4 rangs seulement : Argent (0-249), Or, Diamant, Elite.
      expect(EloRules.computeRank(0), 'Argent');
      expect(EloRules.computeRank(50), 'Argent');
      expect(EloRules.computeRank(99), 'Argent');
      expect(EloRules.computeRank(100), 'Argent');
      expect(EloRules.computeRank(249), 'Argent');
      expect(EloRules.computeRank(250), 'Or');
      expect(EloRules.computeRank(499), 'Or');
      expect(EloRules.computeRank(500), 'Diamant');
      expect(EloRules.computeRank(749), 'Diamant');
      expect(EloRules.computeRank(750), 'Elite');
      expect(EloRules.computeRank(900), 'Elite');
    });
  });

  group('EloRules.applyMatchDelta', () {
    test('ajoute +5 en victoire', () {
      // Règle métier : +5 points par victoire.
      expect(EloRules.applyMatchDelta(100, isWin: true), 105);
    });

    test('retire -5 en defaite', () {
      expect(EloRules.applyMatchDelta(100, isWin: false), 95);
    });

    test('ne descend pas sous 0', () {
      // Cas limite important : un joueur à 3 Elo qui perd reste à 0, pas -2.
      expect(EloRules.applyMatchDelta(3, isWin: false), 0);
      expect(EloRules.applyMatchDelta(0, isWin: false), 0);
    });
  });
}

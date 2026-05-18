// Tests de performance (légers) — logique domaine
// But : montrer que les calculs métier restent rapides même en boucle.
// Ce n'est pas un test de charge serveur, seulement du code Dart local.
// Commande : flutter test test/performance

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/domain/elo_rules.dart';
import 'package:mobile/core/domain/game_rules.dart';

// Seuil volontairement large pour passer sur PC lent / VM de correction.
const _maxElapsedMs = 2000;
const _iterations = 50000;

void main() {
  group('Performance domaine', () {
    test('GameRules.requiredPlayersForMode reste rapide', () {
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < _iterations; i++) {
        GameRules.requiredPlayersForMode('5v5');
        GameRules.isWithinJoinRadius(i % 150);
        GameRules.isValidTeamComposition(mode: '3v3', memberCount: 3);
      }
      stopwatch.stop();
      expect(
        stopwatch.elapsedMilliseconds,
        lessThan(_maxElapsedMs),
        reason:
            '$_iterations iterations en ${stopwatch.elapsedMilliseconds} ms',
      );
    });

    test('EloRules.computeRank reste rapide', () {
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < _iterations; i++) {
        EloRules.computeRank(i % 1000);
        EloRules.applyMatchDelta(i % 200, isWin: i.isEven);
      }
      stopwatch.stop();
      expect(
        stopwatch.elapsedMilliseconds,
        lessThan(_maxElapsedMs),
        reason:
            '$_iterations iterations en ${stopwatch.elapsedMilliseconds} ms',
      );
    });
  });
}

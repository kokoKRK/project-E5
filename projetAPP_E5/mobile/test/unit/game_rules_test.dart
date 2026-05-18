// Tests unitaires — règles de jeu (GameRules)
// Objectif : prouver que les règles du cahier des charges sont respectées
// sans lancer l'app ni Supabase. Commande : flutter test test/unit/game_rules_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/domain/game_rules.dart';

void main() {
  group('GameRules.requiredPlayersForMode', () {
    test('retourne le bon nombre de joueurs par mode', () {
      // Chaque mode impose un effectif fixe (situation 1 : modes 1v1 à 5v5).
      expect(GameRules.requiredPlayersForMode('1v1'), 1);
      expect(GameRules.requiredPlayersForMode('2v2'), 2);
      expect(GameRules.requiredPlayersForMode('3v3'), 3);
      expect(GameRules.requiredPlayersForMode('4v4'), 4);
      expect(GameRules.requiredPlayersForMode('5v5'), 5);
    });

    test('rejette un mode inconnu', () {
      // Cas limite : évite une équipe avec un mode non géré.
      expect(
        () => GameRules.requiredPlayersForMode('6v6'),
        throwsArgumentError,
      );
    });
  });

  group('GameRules.isWithinJoinRadius', () {
    test('accepte une distance <= 100 m', () {
      // Frontière incluse : exactement 100 m = OK pour rejoindre la file.
      expect(GameRules.isWithinJoinRadius(0), isTrue);
      expect(GameRules.isWithinJoinRadius(100), isTrue);
    });

    test('refuse une distance > 100 m', () {
      // Au-delà de 100 m le join doit être refusé (géoloc terrain).
      expect(GameRules.isWithinJoinRadius(100.1), isFalse);
      expect(GameRules.isWithinJoinRadius(250), isFalse);
    });
  });

  group('GameRules.isValidTeamComposition', () {
    test('valide une composition exacte', () {
      // 3v3 avec 3 joueurs = valide ; 5v5 avec 4 = refusé à la création.
      expect(
        GameRules.isValidTeamComposition(mode: '3v3', memberCount: 3),
        isTrue,
      );
      expect(
        GameRules.isValidTeamComposition(mode: '5v5', memberCount: 4),
        isFalse,
      );
    });
  });

  group('GameRules.canSearchPlayers', () {
    test('exige au moins 2 caracteres', () {
      // Limite les appels API sur recherche de pseudo trop courte.
      expect(GameRules.canSearchPlayers('a'), isFalse);
      expect(GameRules.canSearchPlayers('  ab '), isTrue);
    });
  });

  group('GameRules.isNonEmptyTeamName', () {
    test('refuse un nom vide ou blanc', () {
      expect(GameRules.isNonEmptyTeamName(''), isFalse);
      expect(GameRules.isNonEmptyTeamName('   '), isFalse);
      expect(GameRules.isNonEmptyTeamName('Les Sharks'), isTrue);
    });
  });
}

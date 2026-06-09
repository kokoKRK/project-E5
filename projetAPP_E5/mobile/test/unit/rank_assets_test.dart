// Tests unitaires — normalisation des rangs et chemins d'assets.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/domain/rank_assets.dart';

void main() {
  group('RankAssets', () {
    test('imageAssetFor mappe chaque rang', () {
      expect(RankAssets.imageAssetFor('Argent'), RankAssets.argent);
      expect(RankAssets.imageAssetFor('Or'), RankAssets.or);
      expect(RankAssets.imageAssetFor('Diamant'), RankAssets.diamant);
      expect(RankAssets.imageAssetFor('Elite'), RankAssets.elite);
    });

    test('normalise les variantes de casse', () {
      expect(RankAssets.normalize('elite'), 'Elite');
      expect(RankAssets.imageAssetFor('or'), RankAssets.or);
    });
  });
}

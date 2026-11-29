import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';
import 'package:fss_example/alpine_app.dart';

/// Verifies that the stylesheets of the "Bergblick" demo app parse cleanly
/// and that the interesting selectors resolve to the expected styles.
void main() {
  group('Bergblick stylesheets', () {
    final day = FlutterStyleSheet(
        stylesheet: dayStylesheet, strict: true);
    final night = FlutterStyleSheet(
        stylesheet: nightStylesheet, strict: true);

    test('both sheets parse in strict mode', () {
      expect(day.rules, isNotEmpty);
      expect(night.rules, isNotEmpty);
    });

    test('hero resolves a gradient background and card look', () {
      final styles = day.resolveStyles(matchType: 'hero');
      expect(styles.backgroundGradient, isNotNull);
      expect(styles.borderRadius, isNotNull);
      expect(styles.boxShadow, isNotNull);
    });

    test('trail attribute selectors resolve per level', () {
      final easy = day.resolveStyles(
          matchType: 'trail', matchAttributes: {'level': 'easy'});
      final hard = day.resolveStyles(
          matchType: 'trail', matchAttributes: {'level': 'hard'});
      expect(easy.border, isA<Border>());
      expect(hard.border, isA<Border>());
      final easyBorder = easy.border! as Border;
      final hardBorder = hard.border! as Border;
      expect(easyBorder.left.color, isNotNull);
      expect(hardBorder.left.color, isNotNull);
      expect(easyBorder.left.color, isNot(hardBorder.left.color));
    });

    test('badge attribute selectors resolve per level', () {
      final easy = day.resolveStyles(
          matchType: 'badge', matchAttributes: {'level': 'easy'});
      final hard = day.resolveStyles(
          matchType: 'badge', matchAttributes: {'level': 'hard'});
      expect(easy.backgroundColor, isNotNull);
      expect(hard.backgroundColor, isNotNull);
      expect(easy.backgroundColor, isNot(hard.backgroundColor));
    });

    test('night sheet resolves its own palette for shared types', () {
      final hero = night.resolveStyles(matchType: 'hero');
      final dayHero = day.resolveStyles(matchType: 'hero');
      expect(hero.backgroundGradient, isNot(dayHero.backgroundGradient));
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for sizes, min/max constraints, margin, padding and list style parsing.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('properties', () {
    test('Parse sizes', () {
      const input = '''
        test { 
           min-height: 8px;
           height: 9px;
           max-height: 10px;
           min-width: 11px;
           width: 12px;
           max-width: 13px;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.minHeight, 8);
      expect(styles.height, 9);
      expect(styles.maxHeight, 10);
      expect(styles.minWidth, 11);
      expect(styles.width, 12);
      expect(styles.maxWidth, 13);
      expect(
        styles.constraints,
        const BoxConstraints(
          minHeight: 8,
          maxHeight: 10,
          minWidth: 11,
          maxWidth: 13,
        ),
      );
    });

    test('Parse lone min-* sizes keep constraints normalized', () {
      const input = '''
        test {
           min-height: 100vh;
           min-width: 10vw;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      final constraints = styles.constraints!;
      expect(constraints.isNormalized, isTrue);
      expect(constraints.minHeight, FssBase.dummyScreenHeight);
      expect(constraints.maxHeight, double.infinity);
      expect(constraints.minWidth, FssBase.dummyScreenWidth / 10);
      expect(constraints.maxWidth, double.infinity);
    });

    test('Parse relative sizes', () {
      const input = '''
        test { 
           min-height: 10vh;
           height: 50vh;
           max-height: 100vh;
           min-width: 10vw;
           width: 50vw;
           max-width: 100vw;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.minHeight, FssBase.dummyScreenHeight / 10);
      expect(styles.height, FssBase.dummyScreenHeight / 2);
      expect(styles.maxHeight, FssBase.dummyScreenHeight);
      expect(styles.minWidth, FssBase.dummyScreenWidth / 10);
      expect(styles.width, FssBase.dummyScreenWidth / 2);
      expect(styles.maxWidth, FssBase.dummyScreenWidth);
    });

    // -------------------------------------------------------------
    test('Parse margin', () {
      const input = '''
        test { 
           margin: 10px;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.margin, const EdgeInsets.all(10));
    });

    // -------------------------------------------------------------
    test('Parse padding', () {
      const input = '''
        test { 
           padding: 10px;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.padding, const EdgeInsets.all(10));
    });

    // -------------------------------------------------------------
    test('List style decimal', () {
      const input = '''
        test { 
           list-style-type: decimal;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.getListStyleSymbol(0, 10), '0.');
      expect(styles.getListStyleSymbol(5, 10), '5.');
      expect(styles.getListStyleSymbol(10, 10), '10.');
      expect(styles.getListStyleSymbol(-1, 10), '-1.');
      expect(styles.getListStyleSymbol(5, 100), '5.');
    });
    // -------------------------------------------------------------
    test('List style decimal leading zero', () {
      const input = '''
        test { 
           list-style-type: decimal-leading-zero;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.getListStyleSymbol(0, 10), '00.');
      expect(styles.getListStyleSymbol(5, 10), '05.');
      expect(styles.getListStyleSymbol(10, 10), '10.');
      expect(styles.getListStyleSymbol(-1, 10), '-1.');
      // FIX THIS? expect(styles.getListStyleSymbol(-1, 100), '-1.');
      expect(styles.getListStyleSymbol(5, 100), '005.');
    });
    // -------------------------------------------------------------
    test('List style lower latin', () {
      const input = '''
        test { 
           list-style-type: lower-latin;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.getListStyleSymbol(1, 10), 'a.');
      expect(styles.getListStyleSymbol(5, 10), 'e.');
      expect(styles.getListStyleSymbol(10, 10), 'j.');
      expect(styles.getListStyleSymbol(20, 100), 't.');
      // FIX number > 26 expect(styles.getListStyleSymbol(100, 100), '??.');
    });
    // -------------------------------------------------------------
    test('List style upper roman', () {
      const input = '''
        test { 
           list-style-type: upper-roman;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.getListStyleSymbol(1, 10), 'I.');
      expect(styles.getListStyleSymbol(5, 10), 'V.');
      expect(styles.getListStyleSymbol(10, 10), 'X.');
      expect(styles.getListStyleSymbol(20, 100), 'XX.');
      expect(styles.getListStyleSymbol(100, 100), 'C.');
    });
    // -------------------------------------------------------------
    test('List style lower greek', () {
      const input = '''
        test { 
           list-style-type: lower-greek;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.getListStyleSymbol(1, 10), 'α.');
      expect(styles.getListStyleSymbol(5, 10), 'ε.');
      expect(styles.getListStyleSymbol(10, 10), 'κ.');
      expect(styles.getListStyleSymbol(20, 100), 'τ.');
      expect(styles.getListStyleSymbol(100, 100), 'Д.');
    });
  });
}

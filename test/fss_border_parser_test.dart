import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for border, border side and border radius parsing.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('border', () {
    test('Parse border', () {
      const input = '''
        test { 
          border: 3px solid black; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.border?.top.color, const Color(0xff000000));
      expect(styles.border?.top.style, BorderStyle.solid);
      expect(styles.border?.top.width, 3);
    });

    // -------------------------------------------------------------
    test('Parse border side', () {
      const input = '''
        test { 
          border-top: 3px solid black; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.border?.top.color, const Color(0xff000000));
      expect(styles.border?.top.style, BorderStyle.solid);
      expect(styles.border?.top.width, 3);
    });

    // -------------------------------------------------------------
    test('Parse border side values', () {
      const input = '''
        test { 
          border-top-width: 3px; 
          border-top-color: black; 
          border-top-style: solid; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.border?.top.color, const Color(0xff000000));
      expect(styles.border?.top.style, BorderStyle.solid);
      expect(styles.border?.top.width, 3);
    });

    // -------------------------------------------------------------
    test('Parse border radius', () {
      const input = '''
        test { 
          border-radius: 5px; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.borderRadius, BorderRadius.circular(5));
    });

    // -------------------------------------------------------------
    group('elliptical border radius', () {
      test('per-corner two values', () {
        const input = '''
          test {
            border-top-left-radius: 20px 10px;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(
          styles.borderRadius,
          BorderRadius.only(
            topLeft: const Radius.elliptical(20, 10),
          ),
        );
      });

      test('shorthand h / v applies to all corners', () {
        const input = '''
          test {
            border-radius: 20px / 10px;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(
          styles.borderRadius,
          BorderRadius.all(const Radius.elliptical(20, 10)),
        );
      });

      test('shorthand 4-value h / v', () {
        const input = '''
          test {
            border-radius: 20px 10px / 5px 2px;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(
          styles.borderRadius,
          BorderRadius.only(
            topLeft: const Radius.elliptical(20, 5),
            topRight: const Radius.elliptical(10, 2),
            bottomRight: const Radius.elliptical(20, 5),
            bottomLeft: const Radius.elliptical(10, 2),
          ),
        );
      });

      test('single value still circular', () {
        const input = '''
          test {
            border-radius: 5px;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.borderRadius, BorderRadius.circular(5));
      });
    });
  });
}

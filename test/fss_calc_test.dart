import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for the CSS length functions `calc()`, `min()`, `max()` and
/// `clamp()` (see ARCHITECTURE_ANALYSIS.md, item "calc(), min(), max(),
/// clamp() — not supported").
///
/// Scope of the first implementation:
///  - lengths only (px, em, rem, in, ...), no angles or times
///  - `%` values are NOT supported yet (follow-up task)
///  - arithmetic: `+` `-` `*` `/`, parentheses, implicit `unit * number`
///
/// All sizes are asserted against the default baseline:
/// 1rem = 1em = 16px, 1in = 96px.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  FssRuleBlock parse(String css) =>
      parseStylesheet('test { $css }').first.properties;

  double width(String css) => parse(css).width!;

  group('calc()', () {
    test('addition', () {
      expect(width('width: calc(10px + 5px);'), 15);
    });

    test('subtraction', () {
      expect(width('width: calc(10px - 2px);'), 8);
    });

    test('multiplication by unitless number', () {
      expect(width('width: calc(4px * 2);'), 8);
    });

    test('division by unitless number', () {
      expect(width('width: calc(10px / 2);'), 5);
    });

    test('division keeps fractional result', () {
      expect(width('width: calc(10px / 3);'),
          closeTo(10 / 3, 1e-9));
    });

    test('fractional factor', () {
      expect(width('width: calc(5px * 1.5);'), 7.5);
    });

    test('negative literal', () {
      expect(width('width: calc(-5px + 10px);'), 5);
    });

    test('mixed compatible units (rem + px)', () {
      expect(width('width: calc(1rem + 4px);'), 20);
    });

    test('em units resolve against the baseline', () {
      expect(width('width: calc(1em + 4px);'), 20);
    });

    test('inch is converted like any other unit', () {
      expect(width('width: calc(1px + 1in);'), 97);
    });

    test('nested parentheses', () {
      expect(width('width: calc(2 * (3px + 4px));'), 14);
    });

    test('operator precedence: * / before + -', () {
      expect(width('width: calc(10px + 2 * 3px);'), 16);
    });

    test('no whitespace around operators', () {
      expect(width('width: calc(10px+5px);'), 15);
    });

    test('works in margin', () {
      expect((parse('margin: calc(10px + 5px);').margin as EdgeInsets).top,
          15);
    });

    test('works in padding', () {
      expect((parse('padding: calc(10px + 5px);').padding as EdgeInsets).top,
          15);
    });

    test('works in border width', () {
      expect(
        parse('border: calc(2px + 1px) solid black;').border?.top.width,
        3,
      );
    });

    test('works in font-size', () {
      expect(parse('font-size: calc(8px * 2);').textStyle?.fontSize, 16);
    });

    test('works with var() references', () {
      expect(
        parse('--w: 10px; width: calc(var(--w) + 5px);').width,
        15,
      );
    });
  });

  group('calc() errors', () {
    test('multiplying two lengths is invalid', () {
      expect(
        () => width('width: calc(5px * 5px);'),
        throwsA(isA<FssParseException>()),
      );
    });

    test('dangling operator is invalid', () {
      expect(
        () => width('width: calc(10px +);'),
        throwsA(isA<FssParseException>()),
      );
    });

    // MARKER: `%` inside calc() is intentionally not supported in the first
    // implementation. Replace this test with a positive assertion (and update
    // the box models that consume percentages) when % support lands.
    test('percentages are not yet supported', () {
      expect(
        () => width('width: calc(100% - 10px);'),
        throwsA(isA<FssParseException>()),
      );
    });
  });

  group('min()', () {
    test('returns the smaller value', () {
      expect(width('width: min(100px, 50px);'), 50);
    });

    test('mixed compatible units', () {
      expect(width('width: min(1rem, 20px);'), 16);
    });

    test('two arguments', () {
      expect(width('width: min(100px, 50px);'), 50);
    });

    test('more than two arguments', () {
      expect(width('width: min(100px, 50px, 30px);'), 30);
    });
  });

  group('max()', () {
    test('returns the larger value', () {
      expect(width('width: max(10px, 50px);'), 50);
    });

    test('more than two arguments', () {
      expect(width('width: max(10px, 50px, 30px);'), 50);
    });
  });

  group('clamp()', () {
    test('value stays within the bounds', () {
      expect(width('width: clamp(20px, 50px, 100px);'), 50);
    });

    test('value below the bound is raised', () {
      expect(width('width: clamp(20px, 10px, 100px);'), 20);
    });

    test('value above the bound is lowered', () {
      expect(width('width: clamp(20px, 50px, 40px);'), 40);
    });

    test('middle argument may be a calc()', () {
      expect(width('width: clamp(10px, calc(10px + 5px), 100px);'), 15);
    });
  });
}

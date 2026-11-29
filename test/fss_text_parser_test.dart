import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for text related properties (decoration, alignment, spacing, overflow).
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('text', () {
    test('Parse text-decoration', () {
      const input = '''
        test { 
          text-decoration-color: blue; 
          text-decoration-line: underline; 
          text-decoration-style: wavy; 
          text-decoration-thickness: 3px; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textStyle?.decorationColor, const Color(0xff0000ff));
      expect(styles.textStyle?.decoration, TextDecoration.underline);
      expect(styles.textStyle?.decorationStyle, TextDecorationStyle.wavy);
      expect(styles.textStyle?.decorationThickness, 3);
    });

    // -------------------------------------------------------------
    test('Parse outline', () {
      const input = '''
        test { 
          text-stroke: 2px blue; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textStyle?.foreground?.strokeWidth, 2);
      expect(styles.textStyle?.foreground?.color, const Color(0xff0000ff));
    });

    // -------------------------------------------------------------
    test('Parse letter-spacing', () {
      const input = '''
        test { 
          letter-spacing: 10px; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textStyle?.letterSpacing, 10);
    });

    // -------------------------------------------------------------
    test('Parse letter-spacing', () {
      const input = '''
        test { 
          word-spacing: 10px; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textStyle?.wordSpacing, 10);
    });

    // -------------------------------------------------------------
    test('Parse text height', () {
      const input = '''
        test { 
          height: 10px; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textStyle?.height, 10);
    });

    // -------------------------------------------------------------
    test('Parse text-align', () {
      const input = '''
        test { 
          text-align: end; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textAlign, TextAlign.end);
    });

    // -------------------------------------------------------------
    test('Parse vertical-align', () {
      const input = '''
        test { 
          vertical-align: bottom; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.verticalAlign, Alignment.bottomCenter);
    });

    // -------------------------------------------------------------
    test('Parse combined alignment', () {
      const input = '''
        test { 
          text-align: right; 
          vertical-align: bottom; 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.alignment, Alignment.bottomRight);
    });
    test('Parse visibility', () {
      const input = '''
        test { 
          visibility: hidden;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.visible, false);
    });

    // -------------------------------------------------------------
    test('Parse content-visibility', () {
      const input = '''
        test { 
          content-visibility: hidden;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.contentVisible, false);
    });

    // -------------------------------------------------------------
    test('Parse text-overflow', () {
      const input = '''
        test { 
          text-overflow: fade;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.textOverflow, TextOverflow.fade);
    });

    // -------------------------------------------------------------
    test('Parse white-space', () {
      const input = '''
        test { 
          white-space: nowrap;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.whiteSpace, 'nowrap');
      expect(styles.wrapText, false);
    });

    // -------------------------------------------------------------
    test('Parse direction', () {
      const input = '''
        test { 
          direction: rtl;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.direction, TextDirection.rtl);
    });

    // -------------------------------------------------------------
    test('Parse line-height', () {
      const input = '''
        test { 
           line-height: 11px;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.lineHeight, 11);
    });
  });
}

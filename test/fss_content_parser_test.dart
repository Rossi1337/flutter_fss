import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for content string and quote property parsing.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('content', () {
    test('Parse content string', () {
      const input = '''
        test { 
          content: "hello world";
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.transformText(''), 'hello world');
    });

    // -------------------------------------------------------------
    test('Parse content string with escaped quote', () {
      const input = '''
        test { 
          content: "say \\"hi\\"";
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.transformText(''), 'say "hi"');
    });

    // -------------------------------------------------------------
    test('Parse content string with backslash escape', () {
      const input = '''
        test { 
          content: "a\\\\b";
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.transformText(''), 'a\\b');
    });

    // -------------------------------------------------------------
    test('Parse content string with simple escape', () {
      const input = '''
        test { 
          content: "line\\nbreak";
        } ''';
      // In CSS (unlike JS) a simple escape like \n drops the backslash
      // and keeps the character, so this is not a line break.
      final styles = parseStylesheet(input).first.properties;
      expect(styles.transformText(''), 'linenbreak');
    });

    // -------------------------------------------------------------
    test('Parse content string with hex escape', () {
      const input = '''
        test { 
          content: "\\201c";
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.transformText(''), '\u201c');
    });

    // -------------------------------------------------------------
    group('Quote property (open-quote / close-quote)', () {
      test('open-quote uses the CSS default open quote', () {
        const input = '''
          test { 
            content: open-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText(''), '\u201c');
      });

      test('close-quote uses the CSS default close quote', () {
        const input = '''
          test { 
            content: close-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText(''), '\u201d');
      });

      test('quote property overrides the open quote', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb" "\u2039" "\u203a";
            content: open-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText(''), '\u00ab');
      });

      test('quote property overrides the close quote', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb" "\u2039" "\u203a";
            content: close-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText(''), '\u00bb');
      });

      test('quote strings decode hex escapes', () {
        const input = '''
          test { 
            quote: "\\201E \\201F" "x" "y" "z";
            content: open-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        // The space after a hex escape is part of the escape.
        expect(styles.transformText(''), '\u201e\u201f');
      });

      test('nesting level 1 uses the second quote pair', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb" "\u2039" "\u203a";
            content: open-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText('', nesting: 1), '\u2039');
      });

      test('nesting level 1 close-quote uses the second quote pair', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb" "\u2039" "\u203a";
            content: close-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText('', nesting: 1), '\u203a');
      });

      test('nesting cycles through the quote list', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb" "\u2039" "\u203a";
            content: open-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText('', nesting: 2), '\u00ab');
        expect(styles.transformText('', nesting: 3), '\u2039');
      });

      test('default quotes cycle with nesting', () {
        const input = '''
          test { 
            content: close-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText('', nesting: 1), '\u2019');
        expect(styles.transformText('', nesting: 2), '\u201d');
      });

      test('odd number of quotes reuses the last one to close', () {
        const input = '''
          test { 
            quote: 'a' 'b' 'c';
            content: close-quote;
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText('', nesting: 1), 'c');
      });

      test('quote does not affect plain content strings', () {
        const input = '''
          test { 
            quote: "\u00ab" "\u00bb";
            content: "hello";
          } ''';
        final styles = parseStylesheet(input).first.properties;
        expect(styles.transformText(''), 'hello');
      });
    });
  });
}

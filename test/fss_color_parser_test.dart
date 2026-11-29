import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for color value parsing (hex, named, rgb/rgba).
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('color', () {
    test('Parse color hex8', () {
      const input = '''
        test { 
          color: #FF0000FF;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromARGB(255, 0, 0, 255));
    });

    // -------------------------------------------------------------
    test('Parse color hex6', () {
      const input = '''
        test { 
          color: #0000FF;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromARGB(255, 0, 0, 255));
    });

    // -------------------------------------------------------------
    test('Parse color constant', () {
      const input = '''
        test { 
          color: blue;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromARGB(255, 0, 0, 255));
    });

    // -------------------------------------------------------------
    test('Parse color from var', () {
      const input = '''
        test {
          --colvar: blue; 
          color: var(--colvar);
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromARGB(255, 0, 0, 255));
    });

    // -------------------------------------------------------------
    test('Parse color rgb function', () {
      const input = '''
        test { 
          color: rgb( 0, 0, 255 ); 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromARGB(255, 0, 0, 255));
    });

    // -------------------------------------------------------------
    test('Parse color rgba function', () {
      const input = '''
        test { 
          color: rgba( 0, 0, 255, 0.5 ); 
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.color, const Color.fromRGBO(0, 0, 255, 0.5));
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Tests for box-shadow parsing.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('shadow', () {
    test('Parse box-shadow', () {
      const input = '''
        test { 
          box-shadow: 2px 3px 4px 5px blue;
        } ''';
      final styles = parseStylesheet(input).first.properties;
      expect(styles.boxShadow?.offset.dx, 2);
      expect(styles.boxShadow?.offset.dy, 3);
      expect(styles.boxShadow?.blurRadius, 4);
      expect(styles.boxShadow?.spreadRadius, 5);
      expect(styles.boxShadow?.color, const Color(0xff0000ff));
    });
  });
}

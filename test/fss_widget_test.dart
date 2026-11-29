import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fss/fss.dart';

/// Regression tests for the generic [Fss] widget.
///
/// When the content is a String and the resolved display is "block" the
/// content is wrapped into `FssBlock > FssSpan`. The inner [FssSpan] must
/// keep the fss type/id/class, otherwise ID and class rules are silently
/// dropped (see the inheritance_demo example).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const stylesheet = '''
    * { color: red; }
    #text2 { color: blue; }
  ''';

  testWidgets('Fss<T> keeps id/class of string content in the block branch',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FssTheme.withHtmlDefaults(
          stylesheet: stylesheet,
          child: Fss<div>(
            c: Fss<span>(id: 'text2', c: 'Color resolved via ID'),
          ),
        ),
      ),
    );
    await tester.pump();

    final text = find.byType(Text)
            .evaluate()
            .firstWhere((e) => (e.widget as Text).data == 'Color resolved via ID')
            .widget as Text;
    expect(text.style?.color, const Color(0xFF0000FF));
  });

  testWidgets('Fss<T> keeps class of string content in the block branch',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FssTheme.withHtmlDefaults(
          stylesheet:
              '* { color: red; }\n.mark { color: green; }',
          child: Fss<div>(
            c: Fss<span>(clazz: 'mark', c: 'Colored via class'),
          ),
        ),
      ),
    );
    await tester.pump();

    final text = find.byType(Text)
            .evaluate()
            .firstWhere((e) => (e.widget as Text).data == 'Colored via class')
            .widget as Text;
    expect(text.style?.color, const Color(0xFF008000)); // CSS named color "green"
  });
}

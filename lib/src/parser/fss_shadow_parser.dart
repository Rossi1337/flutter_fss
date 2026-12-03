import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_color.dart';
import 'package:fss/src/parser/fss_declaration_parser.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_size.dart';

/// Parses CSS shadow values into Flutter objects.
///
/// Text shadows (`text-shadow`) use [Shadow], box shadows (`box-shadow`)
/// use [BoxShadow]. Both share the `<length>` syntax and are resolved
/// against the given [FssBase].
class FssShadowParser {
  const FssShadowParser(this.ruleBlock, this.base);

  final FssRuleBlock ruleBlock;
  final FssBase base;

  /// Parses `<offset-x> <offset-y> [blur] [color]` into a [Shadow].
  Shadow parseShadow(FssPropertyValue valueDef) {
    final values = splitValues(ruleBlock, valueDef.value);
    final dx = parseSizeDef(valueDef.subValue(values[0]), base: base).getPixelSize(base);
    final dy = values.length > 1
        ? parseSizeDef(valueDef.subValue(values[1]), base: base).getPixelSize(base)
        : 0.0;
    final blur = values.length > 2
        ? parseSizeDef(valueDef.subValue(values[2]), base: base).getPixelSize(base)
        : 0.0;
    final color = values.length > 3
        ? parseColorDef(valueDef.subValue(values[3]))
        : Colors.black;
    return Shadow(offset: Offset(dx, dy), color: color, blurRadius: blur);
  }

  /// Parses `<offset-x> <offset-y> [blur] [spread] [color]` into a [BoxShadow].
  BoxShadow parseBoxShadow(FssPropertyValue valueDef) {
    final values = splitValues(ruleBlock, valueDef.value);
    final dx = parseSizeDef(valueDef.subValue(values[0]), base: base).getPixelSize(base);
    final dy = values.length > 1
        ? parseSizeDef(valueDef.subValue(values[1]), base: base).getPixelSize(base)
        : 0.0;
    final blur = values.length > 2
        ? parseSizeDef(valueDef.subValue(values[2]), base: base).getPixelSize(base)
        : 0.0;
    final spread = values.length > 3
        ? parseSizeDef(valueDef.subValue(values[3]), base: base).getPixelSize(base)
        : 0.0;
    final color = values.length > 4
        ? parseColorDef(valueDef.subValue(values[4]))
        : Colors.black;
    return BoxShadow(
      offset: Offset(dx, dy),
      blurRadius: blur,
      spreadRadius: spread,
      color: color,
    );
  }
}

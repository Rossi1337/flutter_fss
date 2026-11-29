import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_declaration_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_shadow_parser.dart';
import 'package:fss/src/parser/fss_text_value_parser.dart';

/// Parses the text-related CSS properties into a Flutter [TextStyle].
///
/// The [baseline] is needed for resolving `em` units in the text shadow.
class FssTextStyleParser {
  const FssTextStyleParser(this.ruleBlock, this.baseline);

  final FssRuleBlock ruleBlock;
  final FssBase baseline;

  /// Parses the text properties (color, font, decoration, shadow, outline,
  /// spacing, line height) into a [TextStyle].
  TextStyle? parseTextStyle() {
    Color? color = ruleBlock.getColor(FssProperty.color.name);
    FssPropertyValue? propValue;

    final sfValue = ruleBlock.getString(FssProperty.font_style.name);
    final fontStyle = (sfValue == null)
        ? null
        : ((sfValue == 'italic') ? FontStyle.italic : FontStyle.normal);

    var fontFamily = ruleBlock.getString(FssProperty.font_family.name);
    List<String>? fallbackFonts;
    if (fontFamily != null) {
      final fontFaces = splitFunctionParams(ruleBlock, fontFamily);
      final fonts = fontFaces
          .map((e) => e.trim())
          .map((e) => e.startsWith('"') ? e.substring(1) : e)
          .map((e) => e.endsWith('"') ? e.substring(0, e.length - 1) : e)
          .map((e) => ruleBlock.resolveValue(e)!)
          .toList();
      fontFamily = fonts[0];
      fallbackFonts = fonts.length > 1 ? fonts.sublist(1) : null;
    }

    final fontSize = ruleBlock.getSize(FssProperty.font_size.name);

    propValue = ruleBlock.get(FssProperty.font_weight.name);
    final fontWeight = (propValue == null) ? null : parseFontWeight(propValue);

    propValue = ruleBlock.get(FssProperty.text_decoration_line.name);
    final decoration =
        (propValue == null) ? TextDecoration.none : parseTextDecLine(propValue);

    propValue = ruleBlock.get(FssProperty.text_decoration_style.name);
    final decorationStyle = (decoration == null || propValue == null)
        ? null
        : parseTextDecStyle(propValue);

    final decorationColor = decoration == null
        ? null
        : ruleBlock.getColor(FssProperty.text_decoration_color.name);

    final decorationThickness = decoration == null
        ? null
        : ruleBlock.getSize(FssProperty.text_decoration_thickness.name);

    propValue = ruleBlock.get(FssProperty.text_shadow.name);
    final shadows =
        (propValue == null)
            ? null
            : [FssShadowParser(ruleBlock, baseline).parseShadow(propValue)];

    Paint? outline;
    final strokeWidth = ruleBlock.getSize(FssProperty.text_stroke_width.name);
    final strokeCol = ruleBlock.getColor(FssProperty.text_stroke_color.name);
    if (strokeWidth != null && strokeCol != null) {
      outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = strokeCol;
      color = null;
    }

    final letterSpacing = ruleBlock.getSize(FssProperty.letter_spacing.name);
    final wordSpacing = ruleBlock.getSize(FssProperty.word_spacing.name);
    final height = ruleBlock.getSize(FssProperty.height.name);

    return TextStyle(
      color: color,
      fontStyle: fontStyle,
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontFamilyFallback: fallbackFonts,
      decoration: decoration,
      decorationStyle: decorationStyle,
      decorationColor: decorationColor,
      decorationThickness: decorationThickness,
      shadows: shadows,
      foreground: outline,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      height: height,
    );
  }
}

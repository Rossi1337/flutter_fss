import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_background_value_parser.dart';
import 'package:fss/src/parser/fss_declaration_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_text_value_parser.dart';

/// Parses the `background-image` property (URL form) into a Flutter
/// [DecorationImage], including `background-repeat`, `background-size` and
/// `background-position`.
///
/// Gradient values are not handled here; see [FssGradientParser] for those.
class FssBackgroundImageParser {
  const FssBackgroundImageParser(this.ruleBlock);

  final FssRuleBlock ruleBlock;

  /// Parses the `background-image` property into a [DecorationImage].
  ///
  /// Returns `null` if no `background-image` is set or the value is a
  /// gradient.
  DecorationImage? parseBackgroundImage() {
    final imagePath = ruleBlock.get(FssProperty.background_image.name);
    if (imagePath == null) {
      return null;
    }
    if (imagePath.value.contains('gradient(')) {
      return null;
    }

    final img = parseImageSource(imagePath);

    var propValue = ruleBlock.get(FssProperty.background_repeat.name);
    final repeat = propValue == null
        ? ImageRepeat.repeat
        : parseBackgroundRepeat(propValue);

    propValue = ruleBlock.get(FssProperty.background_size.name);
    final BoxFit? boxFit =
        propValue == null ? null : parseBackgroundSize(propValue);

    propValue = ruleBlock.get(FssProperty.background_position.name);
    AlignmentGeometry align = Alignment.topLeft;
    if (propValue != null) {
      final parts = splitValues(ruleBlock, propValue.value);
      final hor = parseTextAlign(FssPropertyValue('', parts[0]));
      final vert = parts.length > 1
          ? parseVertAlign(FssPropertyValue('', parts[1]))
          : null;
      align = combineAlignment(hor, vert) ?? Alignment.center;
    }

    return DecorationImage(
      image: img,
      repeat: repeat,
      fit: boxFit,
      alignment: align,
    );
  }
}

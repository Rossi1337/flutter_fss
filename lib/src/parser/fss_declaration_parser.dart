import 'package:fss/src/exception/fss_parse_exception.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';

/// Signature of a shorthand property parser.
///
/// A shorthand parser takes the raw value text of a shorthand property
/// (e.g. `padding: 10px 20px`) and expands it into the corresponding
/// longhand properties on the current [FssRuleBlock].
typedef ShorthandParser = void Function(
  String valueDef,
  FssRuleBlock currentRule,
  int lineNo,
);

/// Parses a single property definition and adds it to the current rule block.
///
/// [strict] and [warnings] control how an unsupported property name is
/// handled. See [parseStylesheet] for the exact semantics.
void parseFssRule(
  FssRuleBlock currentRule,
  String propName,
  String? valueDef,
  int lineNo, {
  bool strict = false,
  List<String>? warnings,
}) {
  // No value then do nothing.
  if (valueDef == null || valueDef.isEmpty) {
    return;
  }
  var name = propName.toLowerCase().trim();

  // Strip a vendor prefix like "-webkit-" or "-moz-"
  final vendorMatch = RegExp(r'^-(?:webkit|moz|ms|o)-').firstMatch(name);
  if (vendorMatch != null) {
    name = name.substring(vendorMatch.end);
  }

  if (name == FssProperty.font.name) {
    parseFont(valueDef, currentRule, lineNo);
    return;
  }

  final keepCase = name.contains('-image') ||
      name.contains('font-family') ||
      name.startsWith(FssProperty.varPrefix);
  final value = keepCase ? valueDef.trim() : valueDef.toLowerCase().trim();

  // Check if the property is a shorthand property and parse it
  final shortHand = _shorthandParsers[name];
  if (shortHand != null) {
    shortHand(valueDef, currentRule, lineNo);
    return;
  }

  // Check if property is supported. If yes add it to the map
  final isStandardProperty = FssProperty.byName(name) != null;
  if (isStandardProperty ||
      name.startsWith(FssProperty.fssPropertyPrefix) ||
      name.startsWith(FssProperty.varPrefix)) {
    currentRule.update({name: FssPropertyValue(name, value, lineNo)});
  } else if (strict) {
    throw FssParseException(
      'Unsupported property name: "$name" at line $lineNo. Context: "$valueDef"',
    );
  } else {
    warnings?.add(
      'line $lineNo: unsupported property name: "$name". '
      'Context: "$valueDef"',
    );
  }
}

/// Splits a shorthand value into single values and assigns them to the
/// [properties] in order.
void splitShortHand(
  List<String> properties,
  String valueDef,
  FssRuleBlock currentRule,
  int lineNo,
) {
  final values = splitValues(currentRule, valueDef);
  for (int i = 0; i < values.length; i++) {
    if (i < properties.length) {
      parseFssRule(currentRule, properties[i], values[i], lineNo);
    } else {
      break;
    }
  }
}

/// Parses the `border-radius` shorthand.
///
/// Supports the optional `/` form for elliptical corners, e.g.
/// `border-radius: 20px / 10px` or `border-radius: 20px 10px / 5px 2px`. Each
/// line holds 1–4 values in CSS box order (top-left, top-right, bottom-right,
/// bottom-left). Each corner is stored as the horizontal value followed by
/// the optional vertical value, which [FssRuleBlock] turns into a
/// `Radius.elliptical` (or a circle when a single value is given).
void parseBorderRadius(String valueDef, FssRuleBlock currentRule, int lineNo) {
  final corners = [
    FssProperty.border_top_left_radius.name,
    FssProperty.border_top_right_radius.name,
    FssProperty.border_bottom_right_radius.name,
    FssProperty.border_bottom_left_radius.name,
  ];
  final slash = valueDef.split('/');
  final hValues = _expandBoxLine(slash[0]);
  final vValues = slash.length > 1 ? _expandBoxLine(slash[1]) : null;
  for (int i = 0; i < 4; i++) {
    final h = hValues[i];
    final v = vValues == null ? null : vValues[i];
    parseFssRule(
      currentRule,
      corners[i],
      v == null ? h : '$h $v',
      lineNo,
    );
  }
}

/// Splits a CSS box-order line of 1–4 whitespace separated values into the
/// four corner values: top-left, top-right, bottom-right, bottom-left.
List<String> _expandBoxLine(String line) {
  final v = line.trim().split(RegExp(r'\s+'));
  switch (v.length) {
    case 1:
      return [v[0], v[0], v[0], v[0]];
    case 2:
      return [v[0], v[1], v[0], v[1]];
    case 3:
      return [v[0], v[1], v[2], v[1]];
    default:
      return [v[0], v[1], v[2], v[3]];
  }
}

/// Parse the 4 values for: top, right, bottom, left
void parseBoxValues(
  List<String> properties,
  String valueDef,
  FssRuleBlock currentRule,
  int lineNo,
) {
  final sideValues = splitValues(currentRule, valueDef);
  if (sideValues.length == 1) {
    parseFssRule(currentRule, properties[0], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[1], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[2], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[3], sideValues[0], lineNo);
  } else if (sideValues.length == 2) {
    parseFssRule(currentRule, properties[0], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[1], sideValues[1], lineNo);
    parseFssRule(currentRule, properties[2], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[3], sideValues[1], lineNo);
  } else if (sideValues.length == 3) {
    parseFssRule(currentRule, properties[0], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[1], sideValues[1], lineNo);
    parseFssRule(currentRule, properties[2], sideValues[2], lineNo);
    parseFssRule(currentRule, properties[3], sideValues[1], lineNo);
  } else if (sideValues.length >= 4) {
    parseFssRule(currentRule, properties[0], sideValues[0], lineNo);
    parseFssRule(currentRule, properties[1], sideValues[1], lineNo);
    parseFssRule(currentRule, properties[2], sideValues[2], lineNo);
    parseFssRule(currentRule, properties[3], sideValues[3], lineNo);
  }
}

/// Parse the 2 values for: top, bottom
void parseSideValues(
  List<String> properties,
  String valueDef,
  FssRuleBlock currentRule,
  int lineNo,
) {
  final values = splitValues(currentRule, valueDef);
  if (values.length > 1) {
    parseFssRule(currentRule, properties[0], values[0], lineNo);
    parseFssRule(currentRule, properties[1], values[1], lineNo);
  } else {
    parseFssRule(currentRule, properties[0], values[0], lineNo);
    parseFssRule(currentRule, properties[1], values[0], lineNo);
  }
}

/// Parses the `font` shorthand property and splits it into its components.
///
/// Supported grammar (only the size and family slots are required; the
/// leading style / variant / weight slots are optional and may appear in any
/// order before the size):
///
///     font: [ <font-style> | <font-variant> | <font-weight> ]*
///           <font-size> [ / <line-height> ]? <font-family>;
///
/// The whole value is resolved ([FssRuleBlock.resolveValue]) before it is
/// tokenized so that `var()` references – including multi-token ones – are
/// expanded first. The font family is everything after the size and is kept
/// in its original case (it may be a multi-word, quoted name or a comma
/// separated list).
void parseFont(String valueDef, FssRuleBlock currentRule, int lineNo) {
  // Resolve all var() references up front so that multi-token variables are
  // expanded before the value is split into its parts.
  final value = currentRule.resolveValue(valueDef);
  if (value == null) {
    return;
  }
  final tokens = value.trim().split(RegExp(r'\s+'));

  // Walk the leading tokens and classify the optional style / variant /
  // weight slots. Parsing stops at the first token that does not belong to
  // one of those slots, i.e. the mandatory font-size.
  String? style;
  String? weight;
  int i = 0;
  for (; i < tokens.length; i++) {
    final token = tokens[i].toLowerCase();
    switch (token) {
      case 'italic':
      case 'oblique':
        style = token;
        continue;
      case 'small-caps':
        // font-variant is not a separate property here; consume the token so
        // it is not mistaken for the font-size.
        continue;
      case 'normal':
        // 'normal' is the default for both style and weight; just consume
        // the token.
        continue;
      case 'bold':
      case 'bolder':
      case 'lighter':
        weight = token;
        continue;
    }
    // A bare integer in the range 100..900 is a numeric font weight. Other
    // bare numbers (e.g. a unit-less size) are left for the size slot.
    if (RegExp(r'^\d+$').hasMatch(token)) {
      final num = int.tryParse(token);
      if (num != null && num >= 100 && num <= 900) {
        weight = token;
        continue;
      }
    }
    break;
  }

  // Font-size (with optional /line-height) followed by the font family.
  String? size;
  String? lineHeight;
  String family = '';
  if (i < tokens.length && _isFontSizeToken(tokens[i])) {
    final parts = tokens[i].split('/');
    size = parts[0];
    if (parts.length > 1) {
      lineHeight = parts[1];
    }
    family = tokens.sublist(i + 1).join(' ');
  } else {
    // No size present; the remaining tokens are the font family (e.g. the
    // system font keywords caption, icon, ...).
    family = tokens.sublist(i).join(' ');
  }

  if (style != null) {
    parseFssRule(currentRule, FssProperty.font_style.name, style, lineNo);
  }
  if (weight != null) {
    parseFssRule(currentRule, FssProperty.font_weight.name, weight, lineNo);
  }
  if (size != null) {
    parseFssRule(currentRule, FssProperty.font_size.name, size, lineNo);
  }
  if (lineHeight != null) {
    parseFssRule(
      currentRule,
      FssProperty.line_height.name,
      lineHeight,
      lineNo,
    );
  }
  if (family.isNotEmpty) {
    parseFssRule(
      currentRule,
      FssProperty.font_family.name,
      family,
      lineNo,
    );
  }
}

/// Returns true if [token] looks like a font-size: a number, optionally with
/// a unit, optionally followed by `/line-height`.
bool _isFontSizeToken(String token) {
  final main = token.split('/').first;
  return RegExp(r'^\d+(\.\d+)?([a-z%]+)?$').hasMatch(main.toLowerCase());
}

/// Splits function parameter by , supporting functions in functions.
List<String> splitFunctionParams(
  FssRuleBlock currentRule,
  String value, [
  String separator = ',',
]) {
  // remove all function bodies as they may contain ,
  final temp = value.replaceAllMapped(
    RegExp(r'\(.*?\)'),
    (m) => ''.padRight(m.end - m.start, '_'),
  );

  // Now search for , and then split the original value on these positions.
  final separatorMatcher = RegExp(separator).allMatches(temp);
  final List<String> result = [];
  int start = 0;
  for (final match in separatorMatcher) {
    result.add(
        currentRule.resolveValue(value.substring(start, match.start).trim())!);
    start = match.end;
  }
  result.add(currentRule.resolveValue(value.substring(start).trim())!);
  return result;
}

/// Splits a string with multiple values into a list
List<String> splitValues(FssRuleBlock currentRule, String value) =>
    splitFunctionParams(currentRule, value.trim(), r'\s+');

/// Map of shorthand properties to their parsing functions.
///
/// Adding a shorthand is a matter of registering one parser here.
final Map<String, ShorthandParser> _shorthandParsers = {
  FssProperty.padding.name: (String v, FssRuleBlock r, int l) =>
      parseBoxValues([
        FssProperty.padding_top.name,
        FssProperty.padding_right.name,
        FssProperty.padding_bottom.name,
        FssProperty.padding_left.name
      ], v, r, l),
  FssProperty.margin.name: (String v, FssRuleBlock r, int l) => parseBoxValues([
        FssProperty.margin_top.name,
        FssProperty.margin_right.name,
        FssProperty.margin_bottom.name,
        FssProperty.margin_left.name
      ], v, r, l),
  FssProperty.margin_block.name: (String v, FssRuleBlock r, int l) =>
      parseSideValues([
        FssProperty.margin_top.name,
        FssProperty.margin_bottom.name,
      ], v, r, l),
  FssProperty.margin_block_start.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([FssProperty.margin_top.name], v, r, l),
  FssProperty.margin_block_end.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([FssProperty.margin_bottom.name], v, r, l),
  FssProperty.margin_inline.name: (String v, FssRuleBlock r, int l) =>
      parseSideValues([
        FssProperty.margin_left.name,
        FssProperty.margin_right.name,
      ], v, r, l),
  FssProperty.margin_inline_start.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([FssProperty.margin_left.name], v, r, l),
  FssProperty.margin_inline_end.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([FssProperty.margin_right.name], v, r, l),
  FssProperty.border.name: (String v, FssRuleBlock r, int l) => splitShortHand([
        FssProperty.border_width.name,
        FssProperty.border_style.name,
        FssProperty.border_color.name,
      ], v, r, l),
  FssProperty.border_top.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.border_top_width.name,
        FssProperty.border_top_style.name,
        FssProperty.border_top_color.name,
      ], v, r, l),
  FssProperty.border_bottom.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.border_bottom_width.name,
        FssProperty.border_bottom_style.name,
        FssProperty.border_bottom_color.name,
      ], v, r, l),
  FssProperty.border_left.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.border_left_width.name,
        FssProperty.border_left_style.name,
        FssProperty.border_left_color.name,
      ], v, r, l),
  FssProperty.border_right.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.border_right_width.name,
        FssProperty.border_right_style.name,
        FssProperty.border_right_color.name,
      ], v, r, l),
  FssProperty.border_width.name: (String v, FssRuleBlock r, int l) =>
      parseBoxValues([
        FssProperty.border_top_width.name,
        FssProperty.border_right_width.name,
        FssProperty.border_bottom_width.name,
        FssProperty.border_left_width.name,
      ], v, r, l),
  FssProperty.border_color.name: (String v, FssRuleBlock r, int l) =>
      parseBoxValues([
        FssProperty.border_top_color.name,
        FssProperty.border_right_color.name,
        FssProperty.border_bottom_color.name,
        FssProperty.border_left_color.name,
      ], v, r, l),
  FssProperty.border_style.name: (String v, FssRuleBlock r, int l) =>
      parseBoxValues([
        FssProperty.border_top_style.name,
        FssProperty.border_right_style.name,
        FssProperty.border_bottom_style.name,
        FssProperty.border_left_style.name,
      ], v, r, l),
  FssProperty.border_radius.name: (String v, FssRuleBlock r, int l) =>
      parseBorderRadius(v, r, l),
  FssProperty.text_stroke.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.text_stroke_width.name,
        FssProperty.text_stroke_color.name,
      ], v, r, l),
  FssProperty.text_decoration.name: (String v, FssRuleBlock r, int l) =>
      splitShortHand([
        FssProperty.text_decoration_line.name,
        FssProperty.text_decoration_style.name,
        FssProperty.text_decoration_color.name,
      ], v, r, l),
};

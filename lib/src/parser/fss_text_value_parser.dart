import 'package:flutter/material.dart';
import 'package:fss/src/exception/fss_parse_exception.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_size.dart';

/// Parses a text overflow value
TextOverflow parseTextOverflow(FssPropertyValue valueDef) =>
    switch (valueDef.value) {
      'clip' => TextOverflow.clip,
      'ellipsis' => TextOverflow.ellipsis,
      'fade' => TextOverflow.fade,
      _ => throw FssParseException.forValue(valueDef)
    };

/// Parses a text align value
TextAlign parseTextAlign(FssPropertyValue valueDef) => switch (valueDef.value) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      'center' => TextAlign.center,
      'start' => TextAlign.start,
      'end' => TextAlign.end,
      _ => throw FssParseException.forValue(valueDef)
    };

/// Parses a text decoration value
TextDecorationStyle parseTextDecStyle(FssPropertyValue valueDef) =>
    switch (valueDef.value) {
      'dashed' => TextDecorationStyle.dashed,
      'dotted' => TextDecorationStyle.dotted,
      'double' => TextDecorationStyle.double,
      'solid' => TextDecorationStyle.solid,
      'wavy' => TextDecorationStyle.wavy,
      _ => throw FssParseException.forValue(valueDef)
    };

/// Parses a text decoration value
TextDecoration? parseTextDecLine(FssPropertyValue valueDef) =>
    switch (valueDef.value) {
      'none' => TextDecoration.none,
      'underline' => TextDecoration.underline,
      'line-through' => TextDecoration.lineThrough,
      'overline' => TextDecoration.overline,
      _ => throw FssParseException.forValue(valueDef)
    };

/// Parse value for vertical alignment
Alignment parseVertAlign(FssPropertyValue valueDef) => switch (valueDef.value) {
      'top' => Alignment.topCenter,
      'middle' => Alignment.center,
      'center' => Alignment.center,
      // TODO As we use a container this is not fully supported yet
      'baseline' => Alignment.center,
      'bottom' => Alignment.bottomCenter,
      _ => throw FssParseException.forValue(valueDef)
    };

/// Parses the font weight value
FontWeight? parseFontWeight(FssPropertyValue valueDef) =>
    switch (valueDef.value) {
      'normal' => FontWeight.normal,
      'bold' => FontWeight.bold,
      'bolder' => FontWeight.w800,
      'lighter' => FontWeight.w300,
      _ => FontWeight.values[((parseSizeDef(valueDef).value / 100) - 1).toInt()]
    };

/// Helper method to capitalize all words of a text.
String capitalizeAllWords(String input) {
  final result = StringBuffer();
  final words = RegExp(r'([\W-_]+)(\w+\S+)').allMatches(input);
  for (final m in words) {
    final whitespace = m.group(1)!;
    final word = m.group(2)!;
    result
      ..write(whitespace)
      ..write(word[0].toUpperCase())
      ..write(word.substring(1));
  }
  return result.toString();
}

/// Parses a text transform value.
/// The value is a string like "capitalize", "uppercase", "lowercase" etc.
String applyTextTransform(FssPropertyValue? textTransform, String input) =>
    textTransform == null
        ? input
        : switch (textTransform.value) {
            'lowercase' => input.toLowerCase(),
            'uppercase' => input.toUpperCase(),
            'capitalize' => capitalizeAllWords(input),
            _ => input
          };

/// Converts a number to a roman numeral string.
String toRoman(int number) {
  return switch (number) {
    < 1 => '',
    >= 1000 => 'M${toRoman(number - 1000)}',
    >= 900 => 'CM${toRoman(number - 900)}',
    >= 500 => 'D${toRoman(number - 500)}',
    >= 400 => 'CD${toRoman(number - 400)}',
    >= 100 => 'C${toRoman(number - 100)}',
    >= 90 => 'XC${toRoman(number - 90)}',
    >= 50 => 'L${toRoman(number - 50)}',
    >= 40 => 'XL${toRoman(number - 40)}',
    >= 10 => 'X${toRoman(number - 10)}',
    >= 9 => 'IX${toRoman(number - 9)}',
    >= 5 => 'V${toRoman(number - 5)}',
    >= 4 => 'IV${toRoman(number - 4)}',
    >= 1 => 'I${toRoman(number - 1)}',
    _ => throw FssParseException('Number input invalid: $number'),
  };
}

/// Parses a list style type value.
/// The value is a string like "disc", "circle", "square" etc.
String parseListStyleSymbol(String? value, int position, int max) {
  switch (value) {
    // What a shame but the Noto font does not contain these characters!
    case 'disc':
    //  return '\u{2022}';
    case 'circle':
    //  return '\u{2E30}';
    case 'square':
      //  return 'square'; // '\u{2043}'
      break;

    case 'decimal':
      return '$position.';
    case 'decimal-leading-zero':
      return '${position.toString().padLeft('$max'.length, '0')}.';
    case 'lower-alpha':
    case 'lower-latin':
      // Fix this: Does not work nicely if z is reached
      final char = 'a'.codeUnitAt(0) + position - 1;
      return '${String.fromCharCode(char)}.';
    case 'upper-alpha':
    case 'upper-latin':
      // Fix this: Does not work nicely if z is reached
      final char = 'A'.codeUnitAt(0) + position - 1;
      return '${String.fromCharCode(char)}.';
    case 'lower-greek':
      // Fix this: Does not work nicely if z is reached
      final char = 'α'.codeUnitAt(0) + position - 1;
      return '${String.fromCharCode(char)}.';
    case 'lower-roman':
      return '${toRoman(position).toLowerCase()}.';
    case 'upper-roman':
      return '${toRoman(position)}.';
  }
  // A custom string
  return value!;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_angle.dart';
import 'package:fss/src/parser/fss_parser.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';

/// Parses CSS gradient definitions into Flutter [Gradient] objects.
///
/// Supports the linear, radial and sweep gradient syntaxes used by the
/// `background-image` property.
class FssGradientParser {
  const FssGradientParser(this.ruleBlock);

  final FssRuleBlock ruleBlock;

  /// Parses a background-image value of the form
  /// `linear-gradient(...)`, `radial-gradient(...)` or `sweep-gradient(...)`.
  ///
  /// Returns `null` if [propValue] is not a gradient definition.
  Gradient? parseGradient(String propValue, FssPropertyValue imageDef) {
    if (propValue.startsWith('linear-gradient(')) {
      return parseLinearGradient(propValue, imageDef);
    } else if (propValue.startsWith('radial-gradient(')) {
      return parseRadialGradient(propValue, imageDef);
    } else if (propValue.startsWith('sweep-gradient(')) {
      return parseSweepGradient(propValue, imageDef);
    }
    return null;
  }

  LinearGradient parseLinearGradient(
    String propValue,
    FssPropertyValue imageDef,
  ) {
    final spec = propValue.substring(
      propValue.indexOf('(') + 1,
      propValue.lastIndexOf(')'),
    );
    final parts = splitFunctionParams(ruleBlock, spec);

    final List<Color> colors = [];
    final List<double> stops = [];
    var begin = Alignment.bottomCenter;
    var end = Alignment.topCenter;
    bool firstPart = true;
    for (final part in parts) {
      if (firstPart) {
        firstPart = false;
        if (part.startsWith('to ')) {
          final degree = _parseGradientTo(part);
          begin = convertDegreeToAlignment(degree);
          end = convertDegreeToAlignment(degree + 180);
        } else {
          final degree = FssAngle.parse(part).getDegree();
          begin = convertDegreeToAlignment(degree);
          end = convertDegreeToAlignment(degree + 180);
        }
        continue;
      }

      final colStop = splitValues(ruleBlock, part);
      colors.add(
        parseColorDef(
          FssPropertyValue('color', colStop[0], imageDef.lineNo),
        ),
      );
      if (colStop.length == 1) {
        stops.add(-1);
      }
      if (colStop.length > 1) {
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[1], imageDef.lineNo),
          ),
        );
      }
      if (colStop.length > 2) {
        colors.add(
          parseColorDef(
            FssPropertyValue('color', colStop[0], imageDef.lineNo),
          ),
        );
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[2], imageDef.lineNo),
          ),
        );
      }
    }
    final filledStops = _fillGradientStops(stops);

    return LinearGradient(
      colors: colors,
      stops: filledStops,
      begin: begin,
      end: end,
    );
  }

  RadialGradient parseRadialGradient(
    String propValue,
    FssPropertyValue imageDef,
  ) {
    final spec = propValue.substring(
      propValue.indexOf('(') + 1,
      propValue.lastIndexOf(')'),
    );
    final parts = splitFunctionParams(ruleBlock, spec);

    final List<Color> colors = [];
    final List<double> stops = [];
    for (final part in parts) {
      final colStop = splitValues(ruleBlock, part);
      colors.add(
        parseColorDef(
          FssPropertyValue('color', colStop[0], imageDef.lineNo),
        ),
      );
      if (colStop.length == 1) {
        stops.add(-1);
      }
      if (colStop.length > 1) {
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[1], imageDef.lineNo),
          ),
        );
      }
      if (colStop.length > 2) {
        colors.add(
          parseColorDef(
            FssPropertyValue('color', colStop[0], imageDef.lineNo),
          ),
        );
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[2], imageDef.lineNo),
          ),
        );
      }
    }
    final filledStops = _fillGradientStops(stops);

    const radius = 1.0;
    return RadialGradient(
      colors: colors,
      stops: filledStops,
      radius: radius,
    );
  }

  SweepGradient parseSweepGradient(
    String propValue,
    FssPropertyValue imageDef,
  ) {
    final spec = propValue.substring(
      propValue.indexOf('(') + 1,
      propValue.lastIndexOf(')'),
    );
    final parts = splitFunctionParams(ruleBlock, spec);

    final List<Color> colors = [];
    final List<double> stops = [];
    var cssAngle = 0.0;
    var beginSeen = false;
    for (final part in parts) {
      if (!beginSeen) {
        beginSeen = true;
        if (part.toLowerCase().startsWith('from ')) {
          cssAngle = FssAngle.parse(part.substring(5)).getDegree();
          continue;
        }
      }

      final colStop = splitValues(ruleBlock, part);
      colors.add(
        parseColorDef(
          FssPropertyValue('color', colStop[0], imageDef.lineNo),
        ),
      );
      if (colStop.length == 1) {
        stops.add(-1);
      }
      if (colStop.length > 1) {
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[1], imageDef.lineNo),
          ),
        );
      }
      if (colStop.length > 2) {
        colors.add(
          parseColorDef(
            FssPropertyValue('color', colStop[0], imageDef.lineNo),
          ),
        );
        stops.add(
          parsePercent(
            FssPropertyValue('stop', colStop[2], imageDef.lineNo),
          ),
        );
      }
    }
    final filledStops = _fillGradientStops(stops);

    final rotation = (cssAngle - 90.0) * math.pi / 180.0;
    return SweepGradient(
      colors: colors,
      stops: filledStops,
      startAngle: 0.0,
      endAngle: 2 * math.pi,
      transform: GradientRotation(rotation),
    );
  }

  // -- Gradient Utilities ---------------------------------------------------
  double _parseGradientTo(String to) {
    final parts = splitValues(ruleBlock, to);
    parts.removeAt(0);
    parts.sort();
    final dir = parts.fold('', (prev, next) => '$prev $next').trim();
    return parseGradientTo(dir);
  }

  List<double> _fillGradientStops(List<double> stops) {
    final result = List<double>.of(stops);
    if (result.length == 1) {
      if (result.first == -1) {
        result.first = 0.0;
      }
      return result;
    }
    if (result.first == -1) {
      result.first = 0.0;
    }
    if (result.last == -1) {
      result.last = 1.0;
    }
    var start = 0;
    while (start < result.length && result[start] != -1) {
      start++;
    }
    for (; start < result.length; start++) {
      if (result[start] != -1) {
        continue;
      }
      var end = start + 1;
      while (end < result.length && result[end] == -1) {
        end++;
      }
      final from = result[start - 1];
      final to = end < result.length ? result[end] : 1.0;
      final count = end - start;
      for (var k = 0; k < count; k++) {
        result[start + k] = from + (to - from) * (k + 1) / (count + 1);
      }
      start = end - 1;
    }
    return result;
  }
}

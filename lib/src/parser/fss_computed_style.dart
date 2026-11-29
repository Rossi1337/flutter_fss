import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fss/src/border/fss_dashed_border.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_angle.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_size.dart';

/// Converts [FssRuleBlock] properties into Flutter styling objects.
///
/// This class separates the data model ([FssRuleBlock]) from the computed
/// Flutter objects. It holds a reference to the rule block and parent for
/// [var()] resolution and baseline calculations.
class FssComputedStyle {
  final FssRuleBlock ruleBlock;
  final FssRuleBlock? parent;

  FssComputedStyle(this.ruleBlock, {this.parent});

  // -- Memoization ----------------------------------------------------------
  // Derived values are computed once per computed style object. The rule
  // block is treated as immutable once resolved (its only mutating entry
  // point, update(), replaces the whole computed style), so the caches
  // below never need manual invalidation.

  _LazyValue<FssBase>? _baselineLazy;
  _LazyValue<DecorationImage?>? _backgroundImageLazy;
  _LazyValue<Gradient?>? _backgroundGradientLazy;
  _LazyValue<BoxBorder?>? _borderLazy;
  _LazyValue<BorderRadiusGeometry?>? _borderRadiusLazy;
  _LazyValue<TextStyle?>? _textStyleLazy;
  _LazyValue<BoxShadow?>? _boxShadowLazy;
  _LazyValue<BoxConstraints?>? _constraintsLazy;
  _LazyValue<EdgeInsetsGeometry?>? _marginLazy;
  _LazyValue<EdgeInsetsGeometry?>? _paddingLazy;
  _LazyValue<Matrix4?>? _transformMatrixLazy;

  // -- Baseline & Context ---------------------------------------------------
  FssBase _getBaseline() {
    _baselineLazy ??= _LazyValue(_computeBaseline);
    return _baselineLazy!.value;
  }

  FssBase _computeBaseline() {
    final emBase = parent?.getSize(FssProperty.font_size.name);
    final remBase =
        ruleBlock.initialValues?.getSize(FssProperty.font_size.name);

    final screenWidth = FssSize.parse(
      ruleBlock.get(FssProperty.fss_screen_width.name)?.value ??
          FssProperty.fss_screen_width.initialValue!,
    ).value;
    final screenHeight = FssSize.parse(
      ruleBlock.get(FssProperty.fss_screen_height.name)?.value ??
          FssProperty.fss_screen_height.initialValue!,
    ).value;

    return FssBase(
      remBase: remBase,
      emBase: emBase,
      screenWidth: screenWidth,
      screenHeight: screenHeight,
    );
  }

  // -- Background ------------------------------------------------------------
  DecorationImage? get backgroundImage {
    _backgroundImageLazy ??= _LazyValue(_parseBackgroundImage);
    return _backgroundImageLazy!.value;
  }

  DecorationImage? _parseBackgroundImage() {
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

  Gradient? get backgroundGradient {
    _backgroundGradientLazy ??= _LazyValue(_parseBackgroundGradient);
    return _backgroundGradientLazy!.value;
  }

  Gradient? _parseBackgroundGradient() {
    final imageDef = ruleBlock.get(FssProperty.background_image.name);
    if (imageDef == null) {
      return null;
    }
    final propValue = imageDef.value;
    if (propValue.startsWith('linear-gradient(')) {
      return _parseLinearGradient(propValue, imageDef);
    } else if (propValue.startsWith('radial-gradient(')) {
      return _parseRadialGradient(propValue, imageDef);
    } else if (propValue.startsWith('sweep-gradient(')) {
      return _parseSweepGradient(propValue, imageDef);
    }
    return null;
  }

  // -- Border ---------------------------------------------------------------
  BoxBorder? get border {
    _borderLazy ??= _LazyValue(_parseBorder);
    return _borderLazy!.value;
  }

  BoxBorder? _parseBorder() {
    final topSide = ruleBlock.getBorderSide('top');
    final bottomSide = ruleBlock.getBorderSide('bottom');
    final leftSide = ruleBlock.getBorderSide('left');
    final rightSide = ruleBlock.getBorderSide('right');

    if (BorderStyle.none == topSide.style &&
        BorderStyle.none == bottomSide.style &&
        BorderStyle.none == leftSide.style &&
        BorderStyle.none == rightSide.style) {
      return null;
    }

    final topStyle = ruleBlock.getString('border-top-style');
    final bottomStyle = ruleBlock.getString('border-bottom-style');
    final leftStyle = ruleBlock.getString('border-left-style');
    final rightStyle = ruleBlock.getString('border-right-style');

    final simple = {'solid', 'none', 'hidden', 'inset', 'outset', null};
    final onlySolid = simple.contains(topStyle) &&
        simple.contains(bottomStyle) &&
        simple.contains(leftStyle) &&
        simple.contains(rightStyle);

    if (onlySolid) {
      return Border(
        top: topSide,
        bottom: bottomSide,
        left: leftSide,
        right: rightSide,
      );
    }

    return DashPathBorder(
      top: topSide,
      dashTopArray: _parseBorderPattern(topSide, topStyle),
      bottom: bottomSide,
      dashBottomArray: _parseBorderPattern(bottomSide, bottomStyle),
      left: leftSide,
      dashLeftArray: _parseBorderPattern(leftSide, leftStyle),
      right: rightSide,
      dashRightArray: _parseBorderPattern(rightSide, rightStyle),
    );
  }

  BorderRadiusGeometry? get borderRadius {
    _borderRadiusLazy ??= _LazyValue(_parseBorderRadius);
    return _borderRadiusLazy!.value;
  }

  BorderRadiusGeometry? _parseBorderRadius() {
    final tl = ruleBlock.getString(FssProperty.border_top_left_radius.name);
    final tr = ruleBlock.getString(FssProperty.border_top_right_radius.name);
    final br = ruleBlock.getString(FssProperty.border_bottom_right_radius.name);
    final bl = ruleBlock.getString(FssProperty.border_bottom_left_radius.name);
    if (tl == null && tr == null && br == null && bl == null) {
      return null;
    }

    Radius radiusFor(String? value) {
      if (value == null) {
        return Radius.zero;
      }
      final parts = value.trim().split(RegExp(r'\s+'));
      final h = ruleBlock.convert(parts[0]);
      final v = parts.length > 1 ? ruleBlock.convert(parts[1]) : h;
      return Radius.elliptical(h, v);
    }

    return BorderRadius.only(
      topLeft: radiusFor(tl),
      topRight: radiusFor(tr),
      bottomLeft: radiusFor(bl),
      bottomRight: radiusFor(br),
    );
  }

  // -- Text -----------------------------------------------------------------
  TextStyle? get textStyle {
    _textStyleLazy ??= _LazyValue(_parseTextStyle);
    return _textStyleLazy!.value;
  }

  TextStyle? _parseTextStyle() {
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
        (propValue == null) ? null : [_parseShadow(propValue, _getBaseline())];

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

  TextAlign? get textAlign {
    final value = ruleBlock.get(FssProperty.text_align.name);
    return value == null ? null : parseTextAlign(value);
  }

  Alignment? get verticalAlign {
    final propValue = ruleBlock.get(FssProperty.vertical_align.name);
    return propValue == null ? null : parseVertAlign(propValue);
  }

  AlignmentGeometry? get alignment =>
      combineAlignment(textAlign, verticalAlign);

  // -- Box Shadow -----------------------------------------------------------
  BoxShadow? get boxShadow {
    _boxShadowLazy ??= _LazyValue(_parseBoxShadow);
    return _boxShadowLazy!.value;
  }

  BoxShadow? _parseBoxShadow() {
    final value = ruleBlock.get(FssProperty.box_shadow.name);
    return value == null
        ? null
        : _parseBoxShadowInternal(value, _getBaseline());
  }

  // -- Constraints ----------------------------------------------------------
  BoxConstraints? get constraints {
    _constraintsLazy ??= _LazyValue(_parseConstraints);
    return _constraintsLazy!.value;
  }

  BoxConstraints? _parseConstraints() => ruleBlock.maxHeight == null &&
          ruleBlock.minHeight == null &&
          ruleBlock.maxWidth == null &&
          ruleBlock.minWidth == null
      ? null
      : BoxConstraints(
          maxHeight: ruleBlock.maxHeight ?? double.infinity,
          minHeight: ruleBlock.minHeight ?? 0.0,
          maxWidth: ruleBlock.maxWidth ?? double.infinity,
          minWidth: ruleBlock.minWidth ?? 0.0,
        );

  // -- Margins & Padding ----------------------------------------------------
  EdgeInsetsGeometry? get margin {
    _marginLazy ??= _LazyValue(_parseMargin);
    return _marginLazy!.value;
  }

  EdgeInsetsGeometry? _parseMargin() {
    final top = ruleBlock.getSize(FssProperty.margin_top.name);
    final left = ruleBlock.getSize(FssProperty.margin_left.name);
    final bottom = ruleBlock.getSize(FssProperty.margin_bottom.name);
    final right = ruleBlock.getSize(FssProperty.margin_right.name);
    return top == null && left == null && bottom == null && right == null
        ? null
        : EdgeInsets.only(
            top: top ?? 0.0,
            left: left ?? 0.0,
            bottom: bottom ?? 0.0,
            right: right ?? 0.0,
          );
  }

  EdgeInsetsGeometry? get padding {
    _paddingLazy ??= _LazyValue(_parsePadding);
    return _paddingLazy!.value;
  }

  EdgeInsetsGeometry? _parsePadding() {
    final top = ruleBlock.getSize(FssProperty.padding_top.name);
    final left = ruleBlock.getSize(FssProperty.padding_left.name);
    final bottom = ruleBlock.getSize(FssProperty.padding_bottom.name);
    final right = ruleBlock.getSize(FssProperty.padding_right.name);
    return top == null && left == null && bottom == null && right == null
        ? null
        : EdgeInsets.only(
            top: top ?? 0.0,
            left: left ?? 0.0,
            bottom: bottom ?? 0.0,
            right: right ?? 0.0,
          );
  }

  // -- Transform ------------------------------------------------------------
  Matrix4? get transformMatrix {
    _transformMatrixLazy ??= _LazyValue(_parseTransformMatrix);
    return _transformMatrixLazy!.value;
  }

  Matrix4? _parseTransformMatrix() {
    final transDef = ruleBlock.getString(FssProperty.transform.name);
    if (transDef == null || transDef == 'none') {
      return null;
    }
    final Matrix4 result = Matrix4.identity();
    for (final trans in splitValues(ruleBlock, transDef)) {
      final functionSpec =
          trans.substring(trans.indexOf('(') + 1, trans.indexOf(')')).trim();
      if (trans.startsWith('rotate(') || trans.startsWith('rotatez(')) {
        result.multiply(
          Matrix4.rotationZ(FssAngle.parse(functionSpec).getRadians()),
        );
      }
      if (trans.startsWith('rotatex(')) {
        result.multiply(
          Matrix4.rotationX(FssAngle.parse(functionSpec).getRadians()),
        );
      }
      if (trans.startsWith('rotatey(')) {
        result.multiply(
          Matrix4.rotationY(FssAngle.parse(functionSpec).getRadians()),
        );
      }
      if (trans.startsWith('scale(')) {
        final params = splitFunctionParams(ruleBlock, functionSpec);
        result.multiply(
          Matrix4.diagonal3Values(
            FssSize.parse(params[0]).getPixelSize(_getBaseline()),
            params.length > 1
                ? FssSize.parse(params[1]).getPixelSize(_getBaseline())
                : 1.0,
            params.length > 2
                ? FssSize.parse(params[2]).getPixelSize(_getBaseline())
                : 1.0,
          ),
        );
      }

      if (trans.startsWith('scalex(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.diagonal3Values(value, 1.0, 1.0));
      }
      if (trans.startsWith('scaley(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.diagonal3Values(1.0, value, 1.0));
      }
      if (trans.startsWith('scalez(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.diagonal3Values(1.0, 1.0, value));
      }
      if (trans.startsWith('skew(')) {
        final params = splitFunctionParams(ruleBlock, functionSpec);
        result.multiply(
          Matrix4.skew(
            FssAngle.parse(params[0]).getRadians(),
            params.length > 1 ? FssAngle.parse(params[1]).getRadians() : 0,
          ),
        );
      }
      if (trans.startsWith('skewx(')) {
        final value = FssAngle.parse(functionSpec).getRadians();
        result.multiply(Matrix4.skewX(value));
      }
      if (trans.startsWith('skewy(')) {
        final value = FssAngle.parse(functionSpec).getRadians();
        result.multiply(Matrix4.skewY(value));
      }
      if (trans.startsWith('translate(')) {
        final params = splitFunctionParams(ruleBlock, functionSpec);
        result.multiply(
          Matrix4.translationValues(
            FssSize.parse(params[0]).getPixelSize(_getBaseline()),
            params.length > 1
                ? FssSize.parse(params[1]).getPixelSize(_getBaseline())
                : 0,
            params.length > 2
                ? FssSize.parse(params[2]).getPixelSize(_getBaseline())
                : 0,
          ),
        );
      }
      if (trans.startsWith('translatex(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.translationValues(value, 0, 0));
      }
      if (trans.startsWith('translatey(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.translationValues(0, value, 0));
      }
      if (trans.startsWith('translatez(')) {
        final value = FssSize.parse(functionSpec).getPixelSize(_getBaseline());
        result.multiply(Matrix4.translationValues(0, 0, value));
      }
    }

    return result == Matrix4.identity() ? null : result;
  }

  // -- Gradient Parsing (moved from FssRuleBlock) -------------------------
  LinearGradient _parseLinearGradient(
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

  RadialGradient _parseRadialGradient(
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

  SweepGradient _parseSweepGradient(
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

  // -- Helper Methods -------------------------------------------------------
  BorderSide getBorderSide(String side) {
    final colProp = ruleBlock.getColor('border-$side-color');
    var borderColor =
        colProp ?? ruleBlock.getColor(FssProperty.color.name) ?? Colors.black;

    final widthProp = ruleBlock.get('border-$side-width');
    final borderWidth = parseBorderSize(widthProp);

    final styleProp = ruleBlock.get('border-$side-style');
    if (colProp == null && widthProp == null && styleProp == null) {
      return BorderSide.none;
    }

    BorderStyle style = BorderStyle.solid;
    if (styleProp == null ||
        'none' == styleProp.value ||
        'hidden' == styleProp.value) {
      style = BorderStyle.none;
    }

    if ('inset' == styleProp?.value && (side == 'top' || side == 'left')) {
      borderColor = darkenColor(borderColor, 30);
    }
    if ('outset' == styleProp?.value && (side == 'bottom' || side == 'right')) {
      borderColor = darkenColor(borderColor, 30);
    }

    return BorderSide(color: borderColor, width: borderWidth, style: style);
  }

  double convert(String sizeDef) =>
      parseSizeDef(FssPropertyValue('', sizeDef)).getPixelSize(_getBaseline());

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

  // -- Shadow Utilities -----------------------------------------------------
  Shadow _parseShadow(FssPropertyValue valueDef, FssBase base) {
    final values = splitValues(ruleBlock, valueDef.value);
    final dx = parseSizeDef(valueDef.subValue(values[0])).getPixelSize(base);
    final dy = values.length > 1
        ? parseSizeDef(valueDef.subValue(values[1])).getPixelSize(base)
        : 0.0;
    final blur = values.length > 2
        ? parseSizeDef(valueDef.subValue(values[2])).getPixelSize(base)
        : 0.0;
    final color = values.length > 3
        ? parseColorDef(valueDef.subValue(values[3]))
        : Colors.black;
    return Shadow(offset: Offset(dx, dy), color: color, blurRadius: blur);
  }

  BoxShadow _parseBoxShadowInternal(FssPropertyValue valueDef, FssBase base) {
    final values = splitValues(ruleBlock, valueDef.value);
    final dx = parseSizeDef(valueDef.subValue(values[0])).getPixelSize(base);
    final dy = values.length > 1
        ? parseSizeDef(valueDef.subValue(values[1])).getPixelSize(base)
        : 0.0;
    final blur = values.length > 2
        ? parseSizeDef(valueDef.subValue(values[2])).getPixelSize(base)
        : 0.0;
    final spread = values.length > 3
        ? parseSizeDef(valueDef.subValue(values[3])).getPixelSize(base)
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

  // -- Border Pattern -------------------------------------------------------
  List<double> _dashedBorderPattern() {
    final dashDef = ruleBlock.get(FssProperty.fss_dashed_pattern.name);
    if (dashDef != null) {
      final values = splitValues(ruleBlock, dashDef.value);
      return values.map(double.parse).toList();
    }
    return [8.0, 8.0];
  }

  CircularIntervalList<double>? _parseBorderPattern(
    BorderSide side,
    String? style,
  ) {
    if (style == null) {
      return null;
    }
    return switch (style) {
      'dashed' => CircularIntervalList(_dashedBorderPattern()),
      'dotted' => CircularIntervalList([side.width, side.width]),
      'solid' || 'inset' || 'outset' => CircularIntervalList([100000000.0]),
      _ => null
    };
  }

  /// Get the CSS group opacity as a value between [0.0] and [1.0].
  ///
  /// This is computed from the [FssRuleBlock.opacity] property and is used
  /// for applying group-level opacity in widgets.
  double get opacity => ruleBlock.opacity;

  /// Get the background color from the [FssRuleBlock].
  ///
  /// This is a raw color value (not a Flutter Color) as it may contain
  /// CSS variables that need to be resolved by the widget.
  Color? get backgroundColor => ruleBlock.backgroundColor;

  /// Check if the content is visible based on [FssRuleBlock.contentVisible].
  bool get contentVisible => ruleBlock.contentVisible;

  /// Get the width value.
  double? get width => ruleBlock.width;

  /// Get the height value.
  double? get height => ruleBlock.height;

  // Convenience methods for backward compatibility with FssRuleBlock API

  /// Get the foreground color from the [FssRuleBlock].
  Color? get color => ruleBlock.color;

  /// Get a size property from the [FssRuleBlock] (e.g., width, height, margin).
  double? getSize(String propertyName) => ruleBlock.getSize(propertyName);

  /// Get a color property from the [FssRuleBlock] (e.g., background-color, color).
  Color? getColor(String propertyName) => ruleBlock.getColor(propertyName);
}

/// A lazily computed, memoized value.
///
/// The value is computed on first access and cached for the lifetime of
/// this instance. [FssComputedStyle] instances are replaced wholesale when
/// the underlying [FssRuleBlock] is updated, so no invalidation is needed.
class _LazyValue<T> {
  _LazyValue(this._compute);

  final T Function() _compute;

  bool _resolved = false;
  Object? _stored;

  T get value {
    if (!_resolved) {
      _stored = _compute();
      _resolved = true;
    }
    return _stored as T;
  }
}

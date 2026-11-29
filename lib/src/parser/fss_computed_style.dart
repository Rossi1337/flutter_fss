import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_border_parser.dart';
import 'package:fss/src/parser/fss_gradient_parser.dart';
import 'package:fss/src/parser/fss_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_shadow_parser.dart';
import 'package:fss/src/parser/fss_size.dart';
import 'package:fss/src/parser/fss_transform_parser.dart';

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
    return FssGradientParser(ruleBlock)
        .parseGradient(imageDef.value, imageDef);
  }

  // -- Border ---------------------------------------------------------------
  BoxBorder? get border {
    _borderLazy ??= _LazyValue(_parseBorder);
    return _borderLazy!.value;
  }

  BoxBorder? _parseBorder() {
    return FssBorderParser(ruleBlock).parseBorder();
  }

  BorderRadiusGeometry? get borderRadius {
    _borderRadiusLazy ??= _LazyValue(_parseBorderRadius);
    return _borderRadiusLazy!.value;
  }

  BorderRadiusGeometry? _parseBorderRadius() {
    return FssBorderParser(ruleBlock).parseBorderRadius();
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
        (propValue == null)
            ? null
            : [FssShadowParser(ruleBlock, _getBaseline()).parseShadow(propValue)];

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
        : FssShadowParser(ruleBlock, _getBaseline()).parseBoxShadow(value);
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
    return FssTransformParser(ruleBlock, _getBaseline()).parseMatrix();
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

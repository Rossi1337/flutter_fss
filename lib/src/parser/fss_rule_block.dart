import 'package:flutter/material.dart';
import 'package:fss/src/exception/fss_parse_exception.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_background_value_parser.dart';
import 'package:fss/src/parser/fss_border_value_parser.dart';
import 'package:fss/src/parser/fss_color.dart';
import 'package:fss/src/parser/fss_computed_style.dart';
import 'package:fss/src/parser/fss_content_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_size.dart';
import 'package:fss/src/parser/fss_text_value_parser.dart';

/// A list of properties representing all properties of a rule block.
///
/// This will be used for parsing a rule but also to merge and inherit
/// properties into an "applicable rule block" when resolving all rules for a
/// given element.
class FssRuleBlock {
  /// Constructs a rule from the given properties.
  FssRuleBlock(
    Map<String, FssPropertyValue>? properties, {
    FssRuleBlock? parent,
    FssRuleBlock? initialValues,
  })  : _parent = parent,
        _initialValues = initialValues {
    if (properties != null) {
      _properties.addAll(properties);
    }
  }

  final Map<String, FssPropertyValue> _properties = {};
  final FssRuleBlock? _initialValues;
  final FssRuleBlock? _parent;

  // -- Computed Style -------------------------------------------------------
  /// Get or create the computed style for this rule block.
  ///
  /// The computed style is memoized per block. The baseline uses this
  /// block's own [parent] (set when the block was resolved) so that
  /// `em` units resolve against the parent's font size.
  FssComputedStyle getComputedStyle() {
    return _computedStyle ??= FssComputedStyle(this, parent: _parent);
  }

  FssComputedStyle? _computedStyle;

  // -- Core Data Access -----------------------------------------------------

  /// Get the initial values rule block for this rule block.
  ///
  /// This allows resolution of [var()] references to initial CSS variables.
  FssRuleBlock? get initialValues => _initialValues;

  Color? get color => getColor(FssProperty.color.name);

  Color? get backgroundColor => getColor(FssProperty.background_color.name);

  DecorationImage? get backgroundImage => getComputedStyle().backgroundImage;

  Gradient? get backgroundGradient => getComputedStyle().backgroundGradient;

  BoxBorder? get border => getComputedStyle().border;

  BorderRadiusGeometry? get borderRadius => getComputedStyle().borderRadius;

  String get display => getString(FssProperty.display.name) ?? 'inline';

  TextStyle? get textStyle => getComputedStyle().textStyle;

  TextAlign? get textAlign {
    final value = get(FssProperty.text_align.name);
    return value == null ? null : parseTextAlign(value);
  }

  Alignment? get verticalAlign {
    final propValue = get(FssProperty.vertical_align.name);
    return propValue == null ? null : parseVertAlign(propValue);
  }

  AlignmentGeometry? get alignment =>
      combineAlignment(textAlign, verticalAlign);

  BoxShadow? get boxShadow => getComputedStyle().boxShadow;

  bool get visible {
    final value = get(FssProperty.visibility.name);
    return value == null || value.value != 'hidden';
  }

  bool get contentVisible {
    final value = get(FssProperty.content_visibility.name);
    return value == null || value.value != 'hidden';
  }

  TextOverflow? get textOverflow {
    final value = get(FssProperty.text_overflow.name);
    return value == null ? null : parseTextOverflow(value);
  }

  String? get whiteSpace => getString(FssProperty.white_space.name);

  /// The CSS group opacity as a value between [0.0] and [1.0].
  ///
  /// Accepts a plain number (`0.5`, `.5`) or a percentage (`50%`). Values
  /// are clamped to the [0.0, 1.0] range. Defaults to [1.0] (fully
  /// opaque) when the property is not set.
  double get opacity {
    final value = getString(FssProperty.opacity.name);
    if (value == null) {
      return 1.0;
    }
    var v = value.trim();
    double result;
    if (v.endsWith('%')) {
      result = double.parse(v.substring(0, v.length - 1)) / 100.0;
    } else {
      result = double.parse(v);
    }
    return result.clamp(0.0, 1.0);
  }

  /// Should we wrap text or render it in a single line?
  /// This is determined by looking at the white-space property
  bool get wrapText => 'nowrap' != whiteSpace;

  TextDirection? get direction {
    final value = get(FssProperty.direction.name);
    return value == null
        ? null
        : value.value == 'rtl'
            ? TextDirection.rtl
            : TextDirection.ltr;
  }

  double? get lineHeight => getSize(FssProperty.line_height.name);

  double? get maxHeight => getSize(FssProperty.max_height.name);
  double? get minHeight => getSize(FssProperty.min_height.name);
  double? get maxWidth => getSize(FssProperty.max_width.name);
  double? get minWidth => getSize(FssProperty.min_width.name);

  BoxConstraints? get constraints => getComputedStyle().constraints;

  double? get width => getSize(FssProperty.width.name);
  double? get height => getSize(FssProperty.height.name);

  EdgeInsetsGeometry? get margin => getComputedStyle().margin;

  EdgeInsetsGeometry? get padding => getComputedStyle().padding;

  Matrix4? get transformMatrix => getComputedStyle().transformMatrix;

  ImageProvider? getListStyleImage() {
    final imagePath = get(FssProperty.list_style_image.name);
    return imagePath == null ? null : parseImageSource(imagePath);
  }

  String getListStyleSymbol(int position, int max) {
    var value = getString(FssProperty.list_style_type.name);
    value ??= FssProperty.list_style_type.initialValue;
    return parseListStyleSymbol(value, position, max);
  }

  // -- Data Management ------------------------------------------------------

  /// Merges this rule with another one.
  /// All properties that are not null are taken over.
  FssRuleBlock merge(FssRuleBlock? other) {
    final result = FssRuleBlock(
      const {},
      parent: _parent,
      initialValues: _initialValues,
    );
    result._properties.addAll(_properties);
    if (other != null) {
      result._properties.addAll(other._properties);
    }
    return result;
  }

  /// Transforms and replaces text content
  /// This applies the "text_transformation" and "content" to the input text
  ///
  /// [nesting] is the quote nesting level used for `content: open-quote`/
  /// `close-quote` (0 at the top level).
  String transformText(String input, {int nesting = 0}) {
    var result = input;
    result = _replaceContent(result, nesting: nesting);
    result = _applyTextTransform(result);
    return result;
  }

  // -- Property Resolution --------------------------------------------------

  FssPropertyValue? get(String prop) {
    final cache = _getCache;
    if (cache != null && cache.containsKey(prop)) {
      return cache[prop];
    }
    final value = _resolveProperty(prop);
    _getCache ??= {};
    _getCache![prop] = value;
    return value;
  }

  Map<String, FssPropertyValue?>? _getCache;

  FssPropertyValue? _resolveProperty(String prop) {
    var lookup = _properties[prop];

    final propDef = FssProperty.byName(prop);
    final bool inheritingProperty = propDef != null && propDef.inherited;

    // Handle special value 'unset'
    if (lookup != null && lookup.value == 'unset') {
      return inheritingProperty
          ? _parent?.get(lookup.name)
          : _initialValues?.get(lookup.name);
    }

    // Handle special value 'initial'
    if (lookup != null && lookup.value == 'initial' && _initialValues != null) {
      return _initialValues!.get(prop);
    }

    // Handle special value 'inherit'
    if (lookup != null && lookup.value == 'inherit') {
      if (!inheritingProperty) {
        throw FssParseException('Cannot inherit $prop ');
      }
      return _parent?.get(prop);
    }

    // Not found and property allows to inherit from parent
    if (lookup == null && inheritingProperty && _parent != null) {
      lookup = _parent!.get(prop);
    }
    if (lookup == null && _initialValues != null) {
      lookup = _initialValues!.get(prop);
    }
    return _resolve(lookup);
  }

  String? getString(String prop) => get(prop)?.value;

  double? getSize(String prop) {
    final cache = _sizeCache;
    if (cache != null && cache.containsKey(prop)) {
      return cache[prop];
    }
    final propValue = get(prop);
    double? size;
    if (propValue != null) {
      // Inline var() references (e.g. `calc(var(--w) + 10px)`) need
      // string-level resolution before the value can be evaluated.
      final value = propValue.value.contains('var(')
          ? (resolveValue(propValue.value) ?? propValue.value)
          : propValue.value;
      final baseline = _getBaseline();
      size = FssSize.parse(value, base: baseline).getPixelSize(baseline);
    }
    _sizeCache ??= {prop: size};
    return size;
  }

  Map<String, double?>? _sizeCache;

  Color? getColor(String prop) {
    final cache = _colorCache;
    if (cache != null && cache.containsKey(prop)) {
      return cache[prop];
    }
    var propValue = get(prop);
    if (propValue != null && propValue.value == 'currentcolor') {
      propValue = get(FssProperty.color.name);
    }
    final color = propValue == null ? null : parseColorDef(propValue);
    _colorCache ??= {prop: color};
    return color;
  }

  Map<String, Color?>? _colorCache;

  @override
  String toString() {
    final sb = StringBuffer('FssRuleBlock {\n');
    _properties.forEach((key, prop) => sb.writeln('  $key: ${prop.value};'));
    sb.writeln('}');
    return sb.toString();
  }

  BorderSide getBorderSide(String side) {
    final colProp = getColor('border-$side-color');
    var borderColor =
        colProp ?? getColor(FssProperty.color.name) ?? Colors.black;

    final widthProp = get('border-$side-width');
    final borderWidth = parseBorderSize(widthProp);

    final styleProp = get('border-$side-style');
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

  void update(Map<String, FssPropertyValue> properties) {
    _properties.addAll(properties);
    _getCache = null;
    _sizeCache = null;
    _colorCache = null;
    _computedStyle = null;
  }

  // -- Baseline -------------------------------------------------------------

  FssBase _getBaseline() {
    return FssBase(
      remBase: _initialValues?.getSize(FssProperty.font_size.name),
      emBase: _parent?.getSize(FssProperty.font_size.name),
      screenWidth: FssSize.parse(
        get(FssProperty.fss_screen_width.name)?.value ??
            FssProperty.fss_screen_width.initialValue!,
      ).value,
      screenHeight: FssSize.parse(
        get(FssProperty.fss_screen_height.name)?.value ??
            FssProperty.fss_screen_height.initialValue!,
      ).value,
    );
  }

  // -- Value Resolution -----------------------------------------------------

  // Resolves the value of a given property by replacing variables and
  // resolving special property values.
  FssPropertyValue? _resolve(FssPropertyValue? propertyValue) {
    if (propertyValue == null) {
      return null;
    }
    // Handle special value 'none'
    if (propertyValue.value == 'none') {
      return null;
    }

    if (!propertyValue.value.startsWith('var(')) {
      return propertyValue;
    }
    // Try to resolve var.
    final varName = propertyValue.value
        .substring(4, propertyValue.value.lastIndexOf(')'))
        .trim();
    final replacement = get(varName);
    if (replacement == null) {
      return null;
    }

    return _resolve(replacement);
  }

  // Resolves the value by replacing variables and
  // resolving special property values.
  String? resolveValue(String? value) {
    if (value == null) {
      return null;
    }
    // Handle special value 'none'
    if (value == 'none') {
      return null;
    }

    if (!value.contains('var(')) {
      return value;
    }
    // Replace all var(--name) occurrences, working from the end of the
    // string so that the match offsets stay valid.
    final varRegExp = RegExp(r'var\(\s*(--\w[\w-]*)\s*\)');
    final matches = varRegExp.allMatches(value).toList();
    if (matches.isEmpty) {
      return value;
    }
    var resolved = value;
    for (final m in matches.reversed) {
      final varName = m.group(1)!;
      final replacement = resolveValue(get(varName)?.value);
      resolved = resolved.substring(0, m.start) +
          (replacement ?? '') +
          resolved.substring(m.end);
    }
    return resolved;
  }

  // -- Text/Content Transformation ------------------------------------------

  String _applyTextTransform(String input) {
    final textTransform = get(FssProperty.text_transform.name);
    return applyTextTransform(textTransform, input);
  }

  String _replaceContent(String input, {int nesting = 0}) {
    final contentMode = get(FssProperty.content.name);
    final quotesValue = get(FssProperty.quotes.name);
    final quotes = quotesValue == null ? null : parseQuotes(quotesValue.value);
    return replaceContent(contentMode, input, quotes: quotes, nesting: nesting);
  }


  // -- Hash Code & Equality -------------------------------------------------

  /// Value equality over the property map and the parent chain.
  ///
  /// Used by widgets (e.g. [FssParent]) to decide whether a newly resolved
  /// block is semantically the same as a previously resolved one, so that
  /// unchanged subtrees are not marked for rebuild.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FssRuleBlock) return false;
    if (hashCode != other.hashCode) return false;
    return _propertiesEqual(_properties, other._properties);
  }

  bool _propertiesEqual(
    Map<String, FssPropertyValue> a,
    Map<String, FssPropertyValue> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      if (b[key] != value) return false;
    }
    return true;
  }

  @override
  int get hashCode {
    var hash = _parent?.hashCode;
    _properties.forEach((key, value) {
      hash = Object.hash(hash, key, value);
    });
    return hash ?? 0;
  }
}

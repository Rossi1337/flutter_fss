import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_angle.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_declaration_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/parser/fss_size.dart';

/// Parses the CSS `transform` property into a Flutter [Matrix4].
///
/// Length values are resolved against the given [FssBase].
class FssTransformParser {
  const FssTransformParser(this.ruleBlock, this.base);

  final FssRuleBlock ruleBlock;
  final FssBase base;

  /// Parses the `transform` property value.
  ///
  /// Returns `null` if the property is not set, is `none` or the result
  /// is the identity matrix.
  Matrix4? parseMatrix() {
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
            FssSize.parse(params[0], base: base).getPixelSize(base),
            params.length > 1
                ? FssSize.parse(params[1], base: base).getPixelSize(base)
                : 1.0,
            params.length > 2
                ? FssSize.parse(params[2], base: base).getPixelSize(base)
                : 1.0,
          ),
        );
      }

      if (trans.startsWith('scalex(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
        result.multiply(Matrix4.diagonal3Values(value, 1.0, 1.0));
      }
      if (trans.startsWith('scaley(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
        result.multiply(Matrix4.diagonal3Values(1.0, value, 1.0));
      }
      if (trans.startsWith('scalez(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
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
            FssSize.parse(params[0], base: base).getPixelSize(base),
            params.length > 1
                ? FssSize.parse(params[1], base: base).getPixelSize(base)
                : 0,
            params.length > 2
                ? FssSize.parse(params[2], base: base).getPixelSize(base)
                : 0,
          ),
        );
      }
      if (trans.startsWith('translatex(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
        result.multiply(Matrix4.translationValues(value, 0, 0));
      }
      if (trans.startsWith('translatey(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
        result.multiply(Matrix4.translationValues(0, value, 0));
      }
      if (trans.startsWith('translatez(')) {
        final value = FssSize.parse(functionSpec, base: base).getPixelSize(base);
        result.multiply(Matrix4.translationValues(0, 0, value));
      }
    }

    return result == Matrix4.identity() ? null : result;
  }
}

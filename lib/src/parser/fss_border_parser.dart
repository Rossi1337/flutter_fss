import 'package:flutter/material.dart';
import 'package:fss/src/border/fss_dashed_border.dart';
import 'package:fss/src/parser/fss_declaration_parser.dart';
import 'package:fss/src/parser/fss_property.dart';
import 'package:fss/src/parser/fss_rule_block.dart';

/// Parses CSS border properties into Flutter border objects.
///
/// Sides are read via [FssRuleBlock.getBorderSide]; this class adds the
/// logic to combine them into a [BoxBorder] (or a dashed [DashPathBorder])
/// and to compute the [BorderRadiusGeometry].
class FssBorderParser {
  const FssBorderParser(this.ruleBlock);

  final FssRuleBlock ruleBlock;

  /// Parses the `border-*` properties into a [BoxBorder].
  ///
  /// Returns `null` if all sides are `none`.
  BoxBorder? parseBorder() {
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

  /// Parses the `border-*-radius` properties into a [BorderRadiusGeometry].
  ///
  /// Returns `null` if no radius is set.
  BorderRadiusGeometry? parseBorderRadius() {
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
}

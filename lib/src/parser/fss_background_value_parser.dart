import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_property_value.dart';

/// Parses the background repeat style value
ImageRepeat parseBackgroundRepeat(FssPropertyValue valueDef) =>
    switch (valueDef.value) {
      'repeat' => ImageRepeat.repeat,
      'repeat-x' => ImageRepeat.repeatX,
      'repeat-y' => ImageRepeat.repeatY,
      _ => ImageRepeat.noRepeat
    };

/// Parses the background size style value.
///
/// Supports the single-value keywords (`cover`, `contain`, `fill`,
/// `scale-down`, `fit-width`, `fit-height`, `auto`) as well as the two-value
/// form `<width> <height>`.
///
/// Because `BoxFit` cannot express independent x/y sizes, the two-value form
/// is mapped to the closest `BoxFit`:
///
///   `auto auto`   -> `BoxFit.none` (natural size)
///   `100% 100%`   -> `BoxFit.fill`
///   `100% auto`   -> `BoxFit.fitWidth`
///   `auto 100%`   -> `BoxFit.fitHeight`
///   anything else -> `BoxFit.fill` (documented approximation)
BoxFit? parseBackgroundSize(FssPropertyValue valueDef) {
  final parts = valueDef.value.trim().toLowerCase().split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return switch (parts[0]) {
      'contain' => BoxFit.contain,
      'cover' => BoxFit.cover,
      'fill' => BoxFit.fill,
      'scale-down' => BoxFit.scaleDown,
      'fit-width' => BoxFit.fitWidth,
      'fit-height' => BoxFit.fitHeight,
      'auto' => BoxFit.none,
      _ => null,
    };
  }
  final w = parts[0];
  final h = parts.length > 1 ? parts[1] : 'auto';
  if (w == 'auto' && h == 'auto') {
    return BoxFit.none;
  }
  if (w == '100%' && h == 'auto') {
    return BoxFit.fitWidth;
  }
  if (w == 'auto' && h == '100%') {
    return BoxFit.fitHeight;
  }
  // Both dimensions are set (e.g. `100% 100%`) or the combination cannot be
  // expressed exactly by a BoxFit (e.g. `100% 50%`): approximate by
  // stretching the image to fill the box.
  return BoxFit.fill;
}

/// Parses an image source into an ImageProvider
ImageProvider parseImageSource(FssPropertyValue valueDef) {
  if (valueDef.value.toLowerCase().startsWith('http:') ||
      valueDef.value.toLowerCase().startsWith('https:')) {
    return NetworkImage(valueDef.value);
  }
  return AssetImage(valueDef.value);
}

/// Helper method to combine a horizontal and vertical alignment into a single [AlignmentGeometry].
AlignmentGeometry? combineAlignment(TextAlign? hor, Alignment? vert) {
  if (hor == null && vert == null) {
    return null;
  }
  double x = 0.0;
  final y = vert == null ? 0.0 : vert.y;
  bool directional = false;
  if (hor != null) {
    switch (hor) {
      case TextAlign.left:
        x = Alignment.centerLeft.x;
      case TextAlign.right:
        x = Alignment.centerRight.x;
      case TextAlign.start:
        directional = true;
        x = AlignmentDirectional.centerStart.start;
      case TextAlign.end:
        directional = true;
        x = AlignmentDirectional.centerEnd.start;
      case TextAlign.center:
        x = Alignment.center.x;
      case TextAlign.justify:
        x = AlignmentDirectional.centerStart.start;
    }
  }
  return directional ? AlignmentDirectional(x, y) : Alignment(x, y);
}

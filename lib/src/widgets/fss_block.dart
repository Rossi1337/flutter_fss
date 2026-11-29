import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_rule_block.dart';
import 'package:fss/src/widgets/fss_widget.dart';
import 'package:fss/src/widgets/fss_widget_builder.dart';

/// A container that will automatically apply some styles of the applicable [FssRuleBlock]
///
/// This will resolve the applicable rule from the [FssTheme] and then apply some
/// styles to the container like: padding, margin, border, background, box-shadow...
/// So everything which is applicable for a container directly.
class FssBlock extends FssWidget {
  final DecorationImage? imageOverride;

  /// A builder to create the child widget.
  ///
  /// The builder will have access to the applicable FssRule containing all
  /// the styles. Use this if you want to configure your widget with styles.
  /// If a [child] is defined the builder is ignored.
  final FssComputedBuilder? builder;

  /// Creates a new [FssBlock] with the given [builder] method.
  const FssBlock({
    super.key,
    super.child,
    this.builder,
    super.fssType,
    super.fssID,
    super.fssClass,
    super.fssAttributes,
  }) : imageOverride = null;

  /// Creates a new [FssBlock] with the given [imageOverride].
  const FssBlock.withImage({
    super.key,
    required this.imageOverride,
    super.fssType,
    super.fssID,
    super.fssClass,
    super.fssAttributes,
  }) : builder = null;

  @override
  Widget buildContent(BuildContext context, FssRuleBlock applicableRule) {
    final styles = applicableRule.getComputedStyle();
    Widget? content = const SizedBox.shrink();
    if (styles.contentVisible) {
      content = child ?? builder?.call(context, styles);
    }

    return Container(
      padding: styles.padding,
      margin: styles.margin,
      width: styles.width,
      height: styles.height,
      transform: styles.transformMatrix,
      transformAlignment: Alignment.center,
      decoration: BoxDecoration(
        boxShadow: styles.boxShadow == null ? null : [styles.boxShadow!],
        color: styles.backgroundColor,
        image: imageOverride ?? styles.backgroundImage,
        gradient: styles.backgroundGradient,
        border: styles.border,
        borderRadius: styles.borderRadius,
      ),
      alignment: styles.alignment,
      constraints: styles.constraints,
      child: content,
    );
  }
}

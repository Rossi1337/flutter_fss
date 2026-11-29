import 'package:flutter/material.dart';
import 'package:fss/src/parser/fss_computed_style.dart';
import 'package:fss/src/parser/fss_rule_block.dart';

/// Widget builder callback that gives you access to the "applicable properties".
///
/// The builder receives [FssRuleBlock] which contains all the raw properties.
/// You can manually compute values or use [applicableRule.getComputedStyle()]
/// to get pre-computed Flutter styling objects.
typedef FssWidgetBuilder = Widget Function(
  BuildContext context,
  FssRuleBlock applicableRule,
);

/// New builder signature that receives pre-computed [FssComputedStyle].
///
/// This avoids the need to manually compute styles in the builder.
typedef FssComputedBuilder = Widget Function(
  BuildContext context,
  FssComputedStyle styles,
);

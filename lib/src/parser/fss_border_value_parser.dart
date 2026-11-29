import 'package:fss/src/parser/fss_property_value.dart';
import 'package:fss/src/parser/fss_size.dart';

/// Parses a text align value
double parseBorderSize(FssPropertyValue? valueDef) => valueDef == null
    ? 3 // default is medium
    : switch (valueDef.value) {
        'thin' => 1,
        'medium' => 3,
        'thick' => 5,
        _ => parseSizeDef(valueDef).value
      };

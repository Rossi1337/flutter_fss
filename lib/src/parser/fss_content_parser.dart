import 'package:fss/src/parser/fss_property_value.dart';

/// The CSS default for the `quotes` property, decoded:
/// left/right double quote and left/right single quote.
const _defaultQuotes = ['\u201c', '\u201d', '\u2018', '\u2019'];

/// Parses a content replacement value.
///
/// [quotes] is the decoded `quotes` property value (a list of alternating
/// open/close quote strings). If it is null or empty the CSS default is
/// used. [nesting] is the quote nesting level (0 at the top level) and
/// selects the quote pair to use, cycling through the list.
String replaceContent(
  FssPropertyValue? contentMode,
  String input, {
  List<String>? quotes,
  int nesting = 0,
}) {
  var result = input;
  if (contentMode != null) {
    switch (contentMode.value) {
      case 'none':
        break;
      case 'normal':
        break;
      case 'open-quote':
        result = _selectQuote(quotes, nesting, close: false) ?? result;
      case 'close-quote':
        result = _selectQuote(quotes, nesting, close: true) ?? result;
      default:
        // The value is a quoted string that needs to be decoded.
        result = _decodeContentString(contentMode.value);
    }
  }
  return result;
}

/// Selects the quote string for the given nesting level.
///
/// The [quotes] list is read as pairs of open/close quotes, and the
/// nesting level cycles through the pairs. If the list has an odd number
/// of strings, the last string closes its pair as well.
///
/// Returns the CSS default quotes when [quotes] is null or empty, and
/// null for a [nesting] level below zero.
String? _selectQuote(List<String>? quotes, int nesting, {required bool close}) {
  if (nesting < 0) {
    return null;
  }
  final effective =
      (quotes == null || quotes.isEmpty) ? _defaultQuotes : quotes;
  final pairCount = (effective.length + 1) ~/ 2;
  final pairIndex = nesting % pairCount;
  final index =
      (pairIndex * 2 + (close ? 1 : 0)).clamp(0, effective.length - 1);
  return effective[index];
}

/// Parses a `quotes` property value into a list of decoded quote strings.
///
/// The value is a list of strings, each quoted with single or double
/// quotes and possibly containing CSS escape sequences. Whitespace
/// between the strings is ignored.
List<String> parseQuotes(String value) {
  final result = <String>[];
  var i = 0;
  while (i < value.length) {
    final c = value[i];
    if (c != '"' && c != '\'') {
      i++;
      continue;
    }
    // Scan to the matching closing quote, skipping escaped characters.
    var j = i + 1;
    var closed = false;
    while (j < value.length) {
      if (value[j] == '\\' && j + 1 < value.length) {
        j += 2;
        continue;
      }
      if (value[j] == c) {
        closed = true;
        break;
      }
      j++;
    }
    if (!closed) {
      break;
    }
    result.add(_decodeContentString(value.substring(i, j + 1)));
    i = j + 1;
  }
  return result;
}

/// Decode a content string value: strip the surrounding quotes and decode
/// CSS escape sequences.
///
/// A string like `"Say \"hi\""` decodes to `Say "hi"`.
String _decodeContentString(String value) {
  // Only decode if it is a quoted string.
  if (value.length < 2) {
    return value;
  }
  final first = value[0];
  final last = value[value.length - 1];
  final isQuoted = (first == '"' || first == "'") && first == last;
  if (!isQuoted) {
    return value;
  }
  final body = value.substring(1, value.length - 1);
  final result = StringBuffer();
  var i = 0;
  while (i < body.length) {
    final c = body[i];
    if (c == '\\' && i + 1 < body.length) {
      final next = body[i + 1];
      // Hex escape: \[0-9a-fA-F]{1,6}, optionally followed by a space.
      if (RegExp(r'[0-9a-fA-F]').hasMatch(next)) {
        var hex = '';
        var j = i + 1;
        while (j < body.length &&
            hex.length < 6 &&
            RegExp(r'[0-9a-fA-F]').hasMatch(body[j])) {
          hex += body[j];
          j++;
        }
        // A space directly after a hex escape is part of the escape.
        if (j < body.length && (body[j] == ' ' || body[j] == '\n')) {
          j++;
        }
        result.write(String.fromCharCode(int.parse(hex, radix: 16)));
        i = j;
      } else {
        // Simple escape like \n, \t, \" or \\\\ — keep the character.
        result.write(next);
        i += 2;
      }
    } else {
      result.write(c);
      i++;
    }
  }
  return result.toString();
}

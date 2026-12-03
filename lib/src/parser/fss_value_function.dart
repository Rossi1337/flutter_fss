import 'package:fss/src/exception/fss_parse_exception.dart';
import 'package:fss/src/parser/fss_base.dart';
import 'package:fss/src/parser/fss_size.dart';

/// The length functions `calc()`, `min()`, `max()` and `clamp()` and
/// their grammar, as supported in the first implementation pass:
///
/// ```
/// function  := calc '(' expression ')'
///            | min '(' expression (',' expression)* ')'
///            | max '(' expression (',' expression)* ')'
///            | clamp '(' expression ',' expression ',' expression ')'
/// expression := term (('+' | '-') term)*
/// term       := factor (('*' | '/') factor)*
/// factor     := ('+' | '-') factor
///            | '(' expression ')'
///            | function
///            | number [unit]
/// ```
///
/// Only lengths (and unit-less numbers) are supported. `%` values are
/// deliberately not supported yet.

final RegExp _functionNameRegExp =
    RegExp(r'^(calc|min|max|clamp)\s*\(', caseSensitive: false);

/// Whether [def] looks like a value function expression (`calc(...)`,
/// `min(...)`, `max(...)` or `clamp(...)`).
bool isValueFunction(String def) => _functionNameRegExp.hasMatch(def.trim());

/// Parses and evaluates a value function expression.
///
/// [base] provides the values used to convert `em`, `rem`, `vw` etc. It is
/// only required when the expression actually uses those units.
FssSize parseValueFunction(String def, {FssBase? base}) {
  if (!_functionNameRegExp.hasMatch(def.trim())) {
    throw FssParseException('Invalid value function expression: $def');
  }
  final parser = _ExpressionParser(def, base);
  final value = parser.parseExpression();
  parser.expectEnd('end of expression');
  return FssSize(value.px, value.isLength ? 'px' : '');
}

/// A single evaluated expression result.
///
/// [px] is the value in logical pixels (unit-less numbers equal their own
/// value). [isLength] marks whether the value carries a length unit; it is
/// required to enforce the CSS compatibility rules for `+`, `-`, `*` and `/`.
class _Value {
  const _Value(this.px, {required this.isLength});

  final double px;
  final bool isLength;
}

class _ExpressionParser {
  _ExpressionParser(this._input, this._base) : _tokens = _tokenize(_input);

  final String _input;
  final FssBase? _base;
  final List<_Token> _tokens;
  int _pos = 0;

  // -- Recursive descent ---------------------------------------------------

  _Value parseExpression() {
    var result = _parseTerm();
    while (true) {
      if (_peekOperator('+')) {
        _advance();
        final right = _parseTerm();
        if (result.isLength != right.isLength) {
          throw const FssParseException(
              'Cannot add a length and a unit-less number');
        }
        result = _Value(result.px + right.px, isLength: result.isLength);
      } else if (_peekOperator('-')) {
        _advance();
        final right = _parseTerm();
        if (result.isLength != right.isLength) {
          throw const FssParseException(
              'Cannot subtract a length and a unit-less number');
        }
        result = _Value(result.px - right.px, isLength: result.isLength);
      } else {
        return result;
      }
    }
  }

  _Value _parseTerm() {
    var result = _parseFactor();
    while (true) {
      if (_peekOperator('*')) {
        _advance();
        final right = _parseFactor();
        if (result.isLength && right.isLength) {
          throw const FssParseException('Cannot multiply two lengths');
        }
        result = _Value(
          result.px * right.px,
          isLength: result.isLength || right.isLength,
        );
      } else if (_peekOperator('/')) {
        _advance();
        final right = _parseFactor();
        if (right.isLength) {
          throw const FssParseException('Cannot divide by a length');
        }
        result = _Value(result.px / right.px, isLength: result.isLength);
      } else {
        return result;
      }
    }
  }

  _Value _parseFactor() {
    if (_peekOperator('+')) {
      _advance();
      return _parseFactor();
    }
    if (_peekOperator('-')) {
      _advance();
      final value = _parseFactor();
      return _Value(-value.px, isLength: value.isLength);
    }
    if (_peekOperator('(')) {
      _advance();
      final value = parseExpression();
      _expect(')', 'closing parenthesis');
      return value;
    }
    final token = _advance();
    if (token.kind == _TokenKind.number) {
      return _Value(
        _convertToPx(token.number!, token.unit),
        isLength: token.unit != null,
      );
    }
    if (token.kind == _TokenKind.identifier) {
      return _parseFunctionCall(token.identifier!);
    }
    throw FssParseException(
        'Unexpected ${token.op ?? ''} in value function: $_input');
  }

  _Value _parseFunctionCall(String name) {
    _expect('(', 'opening parenthesis');
    final lower = name.toLowerCase();
    if (lower == 'calc') {
      final value = parseExpression();
      _expect(')', 'closing parenthesis');
      return value;
    }
    final values = <_Value>[];
    values.add(parseExpression());
    while (_peekOperator(',')) {
      _advance();
      values.add(parseExpression());
    }
    _expect(')', 'closing parenthesis');
    switch (lower) {
      case 'min':
        _requireAtLeast(values, 2, lower);
        var result = values[0];
        for (final v in values.skip(1)) {
          if (v.px < result.px) result = v;
        }
        return result;
      case 'max':
        _requireAtLeast(values, 2, lower);
        var result = values[0];
        for (final v in values.skip(1)) {
          if (v.px > result.px) result = v;
        }
        return result;
      case 'clamp':
        if (values.length != 3) {
          throw const FssParseException('clamp() requires exactly 3 arguments');
        }
        _requireSameKind(values[0], values[1], 'clamp');
        _requireSameKind(values[1], values[2], 'clamp');
        final v = values[1].px.clamp(values[0].px, values[2].px);
        return _Value(v, isLength: values[1].isLength);
      default:
        throw FssParseException('Unknown function: $name');
    }
  }

  // -- Checks ---------------------------------------------------------------

  static void _requireSameKind(_Value a, _Value b, String op) {
    if (a.isLength != b.isLength) {
      throw FssParseException(
          'Cannot $op a length and a unit-less number in a value function');
    }
  }

  static void _requireAtLeast(List<_Value> values, int n, String fn) {
    if (values.length < n) {
      throw FssParseException('$fn() requires at least $n arguments');
    }
    for (final v in values.skip(1)) {
      _requireSameKind(values[0], v, fn);
    }
  }

  // -- Token access ---------------------------------------------------------

  bool _peekOperator(String op) {
    final token = _pos < _tokens.length ? _tokens[_pos] : null;
    return token != null && token.kind == _TokenKind.op && token.op == op;
  }

  _Token _advance() {
    if (_pos >= _tokens.length) {
      throw FssParseException('Unexpected end of value function: $_input');
    }
    return _tokens[_pos++];
  }

  void _expect(String text, String what) {
    if (!_peekOperator(text)) {
      throw FssParseException('Expected $what in value function: $_input');
    }
    _pos++;
  }

  void expectEnd(String what) {
    if (_pos != _tokens.length) {
      throw FssParseException('Expected $what in value function: $_input');
    }
  }

  // -- Unit conversion ------------------------------------------------------

  double _convertToPx(double value, String? unit) {
    switch (unit) {
      case null || '':
        return value;
      case 'px':
        return value;
      case 'in':
        return value * FssSize.ppi;
      case 'em':
        return _requireBase()!.em * value;
      case 'ex':
        return _requireBase()!.em * value * 0.5;
      case 'rem':
        return _requireBase()!.rem * value;
      case 'vw':
        return _requireBase()!.vw * value;
      case 'vh':
        return _requireBase()!.vh * value;
      case 'vmin':
        final base = _requireBase()!;
        return (base.vw < base.vh ? base.vw : base.vh) * value;
      case 'vmax':
        final base = _requireBase()!;
        return (base.vw > base.vh ? base.vw : base.vh) * value;
      case '%':
        throw const FssParseException(
            'Percentages in calc()/min()/max()/clamp() are not supported yet');
      default:
        throw FssParseException('Unit not supported in value functions: $unit');
    }
  }

  FssBase? _requireBase() {
    if (_base == null) {
      throw const FssParseException(
          'A size baseline (FssBase) is required for this unit');
    }
    return _base;
  }
}

// -- Tokenizer --------------------------------------------------------------

enum _TokenKind { number, identifier, op }

class _Token {
  const _Token(this.kind, {this.number, this.identifier, this.op, this.unit});

  final _TokenKind kind;
  final double? number;
  final String? identifier;
  final String? op;

  /// The unit of a number token.
  final String? unit;
}

List<_Token> _tokenize(String input) {
  final tokens = <_Token>[];
  var i = 0;
  while (i < input.length) {
    final c = input[i];
    if (c == ' ' || c == '\t' || c == '\n' || c == '\r') {
      i++;
      continue;
    }
    if (_isDigit(c) || c == '.') {
      var j = i;
      while (j < input.length && (_isDigit(input[j]) || input[j] == '.')) {
        j++;
      }
      final number =
          double.tryParse(input.substring(i, j)) ??
              (throw FssParseException('Invalid number in value function: $input'));
      String? unit;
      if (j < input.length && _isLetter(input[j])) {
        var k = j;
        while (k < input.length && (_isLetter(input[k]) || input[k] == '%')) {
          k++;
        }
        unit = input.substring(j, k);
        j = k;
      }
      tokens.add(_Token(_TokenKind.number, number: number, unit: unit));
      i = j;
      continue;
    }
    if (_isLetter(c)) {
      var j = i;
      while (j < input.length && _isLetter(input[j])) {
        j++;
      }
      tokens.add(_Token(
        _TokenKind.identifier,
        identifier: input.substring(i, j),
      ));
      i = j;
      continue;
    }
    if (c == '+' || c == '-' || c == '*' || c == '/' ||
        c == '(' || c == ')' || c == ',') {
      tokens.add(_Token(_TokenKind.op, op: c));
      i++;
      continue;
    }
    throw FssParseException(
        'Unexpected character "$c" in value function: $input');
  }
  return tokens;
}

bool _isDigit(String c) {
  final code = c.codeUnitAt(0);
  return code >= 0x30 && code <= 0x39;
}

bool _isLetter(String c) {
  final code = c.codeUnitAt(0);
  return (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);
}

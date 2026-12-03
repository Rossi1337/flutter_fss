// ignore_for_file: avoid_print

// Generates `docs/CSS_COVERAGE.md` — the FSS CSS property coverage matrix.
//
// Data source: https://github.com/mdn/browser-compat-data (MDN Browser
// Compatibility Data), directory `css/properties/` (one JSON file per CSS
// property, including vendor-prefixed ones).
//
// The script:
//   1. downloads the browser-compat-data tarball into `.cache/`,
//   2. reads every `css/properties/*.json`,
//   3. cross-references the property names against the `FssProperty` enum
//      in `lib/src/parser/fss_property.dart`,
//   4. writes `docs/CSS_COVERAGE.md`.
//
// Usage (from the repo root):
//   fvm dart tool/generate_coverage.dart
//
// Requires network access and `tar` (for extracting the tarball).

import 'dart:convert';
import 'dart:io';

/// Browsers counted for the "browser support" score, in table column order.
const _majorBrowsers = ['chrome', 'firefox', 'safari', 'edge', 'opera'];

/// Curated notes for the matrix. Keep entries short; they appear verbatim
/// in the Markdown table.
const _notes = {
  'background-image':
      'url, asset name, linear/radial/sweep gradient, calc()/var() values',
  'background-color': 'color + gradients',
  'font': 'shorthand (style, weight, size, line-height, family)',
  'line-height': 'numeric, size, calc()/var()',
  'opacity': 'renders a Flutter [Opacity] widget',
  'transform': 'translate/rotate/scale; no matrix()/perspective()',
  'box-shadow': 'inset, multiple shadows, calc()/var()',
  'text-shadow': 'multiple shadows, calc()/var()',
  'text-decoration': 'line, style, color, thickness (incl. shorthand)',
  'border-radius': '4 corners, size + calc()/var()',
  'background-position': 'also `center`; no `%`/`px` offsets',
  'background-size':
      'contain/cover/fill/scale-down/fit-width/fit-height/auto, size',
  'text-overflow': 'ellipsis, clip',
  'white-space': 'normal, nowrap, pre, pre-wrap, pre-line, break-spaces',
  'word-spacing': 'size + calc()/var()',
  'letter-spacing': 'size + calc()/var()',
  'list-style-type': 'disc, circle, square, decimal, …, none',
  'list-style-image': 'url / asset name',
  'content-visibility': 'visible, hidden, auto',
  'text-stroke':
      'shorthand (width, color) via text-stroke-width/-color',
  'visibility': 'visible, hidden',
  'overflow': 'visible, hidden, auto, scroll',
  'accent_color': 'non-standard FSS name for accent-color',
  'margin': 'shorthand; incl. block/inline logical properties',
  'padding': 'shorthand',
  'border': 'shorthand; per side (top/right/bottom/left), style, color, width',
  'height': 'size; % not supported (open decision, see ARCHITECTURE_ANALYSIS)',
  'width': 'size; % not supported (open decision, see ARCHITECTURE_ANALYSIS)',
  'max-height': 'size',
  'max-width': 'size',
  'min-height': 'size',
  'min-width': 'size',
  'font-size': 'size, em/rem/vw/vh, calc()/var(); % not yet',
  'color': 'all FSS color formats (hex, rgb/rgba, hsl, named, …)',
  'content': 'normal, none, string, url, counter(), var()',
  'display': 'block, inline, inline-block, flex, none',
  'direction': 'ltr, rtl',
  'vertical-align': 'baseline, top, middle, bottom, …',
  'text-align': 'left, right, center, justify, start, end',
  'text-transform': 'none, capitalize, uppercase, lowercase',
};

void main() {
  // Walk up from the current directory until we find the fss repo root
  // (the directory containing pubspec.yaml). This lets the script be invoked
  // from any sub-directory.
  Directory? dir = Directory.current;
  while (dir != null && !File('${dir.path}/pubspec.yaml').existsSync()) {
    dir = dir.parent;
  }
  if (dir == null) {
    stderr.writeln('Could not find the fss repo root (no pubspec.yaml found ');
    exitCode = 1;
    return;
  }
  Directory.current = dir;

  final cache = Directory('.cache');
  if (!cache.existsSync()) cache.createSync(recursive: true);
  final tarball = File('.cache/bcd.tar.gz');

  print('Downloading browser-compat-data …');
  final result = Process.runSync(
    'curl',
    [
      '-sL',
      'https://codeload.github.com/mdn/browser-compat-data/tar.gz/refs/heads/main',
      '-o',
      tarball.path,
    ],
  );
  if (result.exitCode != 0 || tarball.lengthSync() < 1024) {
    stderr.writeln('Failed to download browser-compat-data: '
        '${result.stderr}');
    exitCode = 1;
    return;
  }
  final tar = Process.runSync('tar', ['-xzf', tarball.path, '-C', cache.path]);
  if (tar.exitCode != 0) {
    stderr.writeln('tar failed: ${tar.stderr}');
    exitCode = 1;
    return;
  }

  // Find the extracted repo root (top-level dir containing `css/properties`).
  final propsDir = cache.listSync(recursive: true).firstWhere(
        (e) => e.path.endsWith('css/properties'),
        orElse: () => throw StateError('css/properties not found in '
            'browser-compat-data tarball'),
      );
  if (propsDir is! Directory) {
    stderr.writeln('Unexpected entry for css/properties');
    exitCode = 1;
    return;
  }

  print('Reading ${propsDir.path} …');
  final props = propsDir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .map(_parseProperty)
      .whereType<Prop>()
      .where(_isProperty)
      .toList();

  final fssProps = _fssPropertyNames();
  print('Parsed ${props.length} properties, '
      '${fssProps.length} FSS properties known.');

  final bcNames = props.map((p) => _norm(p.name)).toSet();
  // FSS properties that MDN BC data does not track under that exact name
  // (e.g. FSS-only `-fss-*` props, or props BC only knows vendor-prefixed).
  final fssOnly = fssProps
      .where((n) => !bcNames.contains(_norm(n)))
      .toList()
    ..sort();

  final supported = <Prop>[];
  final missing = <Prop>[];
  final vendor = <Prop>[];
  final deprecated = <Prop>[];

  for (final p in props) {
    final norm = _norm(p.name);
    if (fssProps.contains(norm)) {
      supported.add(p);
    } else if (p.isVendor) {
      vendor.add(p);
    } else if (p.deprecated) {
      deprecated.add(p);
    } else {
      missing.add(p);
    }
  }

  supported.sort((a, b) => a.name.compareTo(b.name));
  missing.sort((a, b) {
    final byScore = b.supportScore.compareTo(a.supportScore);
    return byScore != 0 ? byScore : a.name.compareTo(b.name);
  });
  deprecated.sort((a, b) => a.name.compareTo(b.name));

  final core = props.where((p) => !p.isVendor && !p.deprecated).toList();
  final sb = StringBuffer()
    ..writeln('<!-- AUTO-GENERATED FILE — do not edit by hand.')
    ..writeln('Generated by `fvm dart tool/generate_coverage.dart` on '
        '${DateTime.now().toIso8601String().substring(0, 10)}')
    ..writeln('Data source: [MDN Browser Compatibility Data](https://github.com/mdn/browser-compat-data) (`css/properties/`). -->')
    ..writeln('')
    ..writeln('# FSS CSS Coverage Matrix')
    ..writeln('')
    ..writeln('This matrix compares the CSS properties tracked by MDN '
        'Browser Compatibility Data against the properties FSS supports '
        'today (the `FssProperty` enum in `lib/src/parser/fss_property.dart`).')
    ..writeln('')
    ..writeln('## Summary')
    ..writeln('')
    ..writeln('| Metric | Value |')
    ..writeln('|---|---|')
    ..writeln('| Standard CSS properties (excl. vendor-prefixed, non-deprecated) | '
        '${core.length} |')
    ..writeln('| **FSS supported** | **${supported.length} '
        '(${(supported.length / core.length * 100).round()}% of standard)** |')
    ..writeln('| Missing (candidate roadmap) | ${missing.length} |')
    ..writeln('| Vendor-prefixed (out of scope) | ${vendor.length} |')
    ..writeln('| Deprecated (excluded) | ${deprecated.length} |')
    ..writeln('')
    ..writeln('_Browser support_ = how many of the five major browsers '
        '(Chrome, Firefox, Safari, Edge, Opera) implement the property — '
        'used to prioritize the missing list.')
    ..writeln('')
    ..writeln('---')
    ..writeln('')
    ..writeln('## Supported properties')
    ..writeln('');
  _writeTable(sb, supported);
  sb
    ..writeln('')
    ..writeln('### Supported, but not tracked under this name in BC data')
    ..writeln('')
    ..writeln('FSS supports these, but MDN BC data has no entry under the '
        'exact name (either FSS-proprietary or vendor-only in BC data):');
  for (final n in fssOnly) {
    final name = '`$n`';
    sb.writeln('- $name — ${_fssOnlyNote(n)}');
  }
  sb
    ..writeln('')
    ..writeln('---')
    ..writeln('')
    ..writeln('## Missing properties (prioritized by browser support)')
    ..writeln('')
    ..writeln('Sorted by browser support (most widely used first), then '
        'alphabetically. This is the candidate list for future FSS support; '
        'layout-only properties (flex/grid/float/positioning) are '
        'deliberately out of scope by design.')
    ..writeln('');
  _writeTable(sb, missing);
  sb
    ..writeln('')
    ..writeln('---')
    ..writeln('')
    ..writeln('## Deprecated properties (excluded from the counts)')
    ..writeln('');
  _writeTable(sb, deprecated);
  sb
    ..writeln('')
    ..writeln('## Vendor-prefixed properties (out of scope)')
    ..writeln('')
    ..writeln(vendor.map((p) => p.name).join(', '))
    ..writeln('');

  final out = File('docs/CSS_COVERAGE.md');
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(sb.toString());
  print('Wrote ${out.path} '
      '(${supported.length} supported / ${core.length} standard = '
      '${(supported.length / core.length * 100).round()}%).');
}

/// Curated override table wins; fall back to the generic `_notes`.
String _note(Prop p) => _notes[_norm(p.name)] ?? '';

void _writeTable(StringBuffer sb, List<Prop> props) {
  sb
    ..writeln('| Property | Browser support | FSS notes |')
    ..writeln('|---|---|---|');
  for (final p in props) {
    final note = _note(p);
    final flag = p.experimental ? ' (experimental)' : '';
    sb.writeln('| [`${p.name}`](${p.mdnUrl}) | '
        '${p.supportDetail} (${p.supportScore}/5) | '
        '${note.isNotEmpty ? note : flag.isNotEmpty ? flag : '—'} |');
  }
}

bool _isProperty(Prop p) => p.supportBrowsers.isNotEmpty;

/// A browser counts as supporting the property if it has any
/// `version_added` entry — either a single object or a list of entries
/// (unprefixed + prefixed variants).
bool _isSupported(dynamic v) {
  if (v is Map) return v['version_added'] != null;
  if (v is List) {
    return v.any((e) => e is Map && e['version_added'] != null);
  }
  return false;
}

Prop? _parseProperty(File file) {
  final Map<String, dynamic> root = jsonDecode(file.readAsStringSync());
  final css = root['css'];
  final Map<String, dynamic>? properties =
      css is Map<String, dynamic> ? css['properties'] : null;
  if (properties == null) return null;
  for (final name in properties.keys) {
    final Map<String, dynamic> prop = properties[name]!;
    final Map<String, dynamic> compat = prop['__compat']!;
    final Map<String, dynamic> status = compat['status'] ?? {};
    final Map<String, dynamic> browsers = compat['support'] is Map
        ? compat['support'] as Map<String, dynamic>
        : <String, dynamic>{};
    return Prop(
      name: name,
      mdnUrl: (compat['mdn_url'] as String?) ??
          'https://developer.mozilla.org/en-US/docs/Web/CSS/$name',
      supportBrowsers: browsers.keys
          .where((b) => b != 'ie' && _majorBrowsers.contains(b))
          .where((b) => _isSupported(browsers[b]))
          .toSet(),
      experimental: (status['experimental'] as bool?) ?? false,
      deprecated: (status['deprecated'] as bool?) ?? false,
    );
  }
  return null;
}

Set<String> _fssPropertyNames() {
  final src = File('lib/src/parser/fss_property.dart').readAsStringSync();
  final re = RegExp(r"_\('([a-z_-]+)'");
  final names = <String>{};
  for (final m in re.allMatches(src)) {
    names.add(m.group(1)!);
  }
  return names;
}

String _norm(String s) => s.toLowerCase();

String _fssOnlyNote(String n) {
  if (n.startsWith('-fss-')) return 'FSS-proprietary';
  if (n == 'accent_color') {
    return 'FSS spells it with an underscore; MDN BC data tracks the '
        'standard name `accent-color`';
  }
  if (n == 'quote') {
    return 'FSS spells it `quote`; MDN BC data tracks the standard '
        'name `quotes`';
  }
  if (n.startsWith('text-stroke')) {
    return 'MDN only tracks the `-webkit-text-stroke*` variants; '
        'FSS supports the unprefixed names';
  }
  return '';
}

class Prop {
  Prop({
    required this.name,
    required this.mdnUrl,
    required this.supportBrowsers,
    required this.experimental,
    required this.deprecated,
  });

  final String name;
  final String mdnUrl;
  final Set<String> supportBrowsers;
  final bool experimental;
  final bool deprecated;

  bool get isVendor =>
      name.startsWith('-webkit-') ||
      name.startsWith('-moz-') ||
      name.startsWith('-ms-') ||
      name.startsWith('-o-');

  int get supportScore =>
      _majorBrowsers.where(supportBrowsers.contains).length;

  String get supportDetail {
    final marks = _majorBrowsers
        .map((b) => supportBrowsers.contains(b) ? '✓' : '✗')
        .join(' ');
    return marks;
  }
}

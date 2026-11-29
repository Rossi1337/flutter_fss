import 'dart:core';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fss/fss.dart';

// The "Bergblick" demo application.
//
// This is a small, real app (an alpine weather & trail overview) which is
// themed entirely from FSS stylesheets. Nothing in the widget tree carries
// colors or sizes: everything visual comes from the two stylesheets below.
//
// What is showcased here:
//  * A complete app themed via FssTheme.withAppDefaults
//  * Custom element types (header, hero, tile, day, trail, badge, toggle,
//    footer) resolved from fssType
//  * Class selectors (.app) and the universal selector *
//  * Attribute selectors trail[level=hard], badge[level=easy] driven by
//    the attr map of an Fss widget
//  * Gradients (linear-gradient, radial-gradient), box-shadow,
//    per-corner border-radius, dashed borders, text-shadow, letter-spacing,
//    text-transform, opacity
//  * Inheritance: text colors flow from containers down to FssSpans
//  * Material variables: var(--mat-color-primary) in the stylesheet
//  * A media query which adapts the layout for narrow screens
//  * Live re-theming: the sun/moon toggle swaps the whole stylesheet at
//    runtime and rebuilds the FssTheme
//
// Run it with: fvm flutter run --target=lib/alpine_app.dart

/// The stylesheet for the day look.
const dayStylesheet = '''
/* ===== Base ========================================================= */

/* The universal selector sets the font for every fss element. */
* {
  font-family: Roboto;
}

/* The root container of the app. The content scrolls inside it, so the
   block must not carry min/max size constraints (they would be forwarded
   to the scroll view as unbounded). */
.app {
  background-color: #eef2f6;
  padding: 14px 0;
  --topo-line-color: #403d72b4;
}

/* ===== Header ======================================================= */

/* Custom element type: resolved by fssType: 'header'.
   A linear gradient plus a bottom-only border radius. */
header {
  background-image: linear-gradient(135deg, #1e3a5f 0%, #3d72b4 100%);
  background-origin: border-box;
  background-clip: content-box, border-box;
  border-radius: 0 0 32px 32px;
  padding: 26px 18px 18px 18px;
  margin: 0 12px;
  color: white;
  box-shadow: 0 2px 6px 0 #1e3a5f;
}

h1 {
  font-size: 30px;
  font-weight: 300;
  letter-spacing: 2px;
  color: #ffffff;
  text-transform: uppercase;
  text-shadow: 0 2px 6px rgba(0, 0, 0, 0.4);
}

header-sub {
  color: rgba(255, 255, 255, 0.75);
  font-size: 13px;
  letter-spacing: 0.5px;
}

/* The sun/moon toggle chip. Demonstrates a Material variable from
   the theme bridge (--mat-color-primary). */
toggle {
  background-color: var(--mat-color-primary);
  border-radius: 24px;
  padding: 10px 20px;
  color: white;
  box-shadow: 0 4px 14px 0 #000000;
}

/* ===== Hero (current weather) ======================================= */

/* A radial gradient as background, card look via radius + shadow. */
hero {
  background-image: radial-gradient(#a8d8f0 0%, #4a90d9 70%);
  border-radius: 20px;
  padding: 26px 16px;
  margin: 14px 12px 18px 12px;
  text-align: center;
  color: white;
  box-shadow: 0 2px 6px 0 #4a90d9;
}

temp {
  font-size: 64px;
  font-weight: bold;
  letter-spacing: 2px;
  text-shadow: 0 3px 8px rgba(0, 0, 0, 0.35);
}

condition {
  font-size: 20px;
  font-weight: bold;
}

place {
  color: rgba(255, 255, 255, 0.85);
  font-size: 13px;
  letter-spacing: 0.5px;
}

/* ===== Stat tiles =================================================== */

tile-row {
  margin: 0 8px;
  background-color: transparent;
}

/* A card shown three times in a row. Centered text aligns the
   column of spans. */
tile {
  background-color: white;
  border-radius: 16px;
  padding: 14px 6px 10px 6px;
  margin: 0 5px;
  text-align: center;
  color: #27405e;
  box-shadow: 0 2px 6px 0 #27405e;
}

tile-icon {
  font-size: 26px;
}

/* The sun is a monochrome glyph that would inherit the dark text color;
   give it a warm yellow so it reads as a sun. */
tile-icon[icon=sun] { color: #f5a623; }

tile-value {
  font-size: 20px;
  font-weight: bold;
}

tile-label {
  font-size: 11px;
  text-transform: uppercase;
  letter-spacing: 1.5px;
  color: #7d90a5;
}

/* ===== Section titles ================================================ */

/* display: block is required: an h2 without it resolves as inline
   (FssSpan) and would silently ignore margin and padding.
   background-color: transparent overrides the system default
   (surface/white) that every block would otherwise pick up. */
h2 {
  display: block;
  font-size: 28px;
  font-weight: bold;
  color: #1e3a5f;
  margin: 10px 0 0 0;
  padding: 12px 4px;
  text-align: center;
  background-color: transparent;
  text-shadow: 2px 2px 4px #8ba5c2;
}

/* ===== Forecast list ================================================= */

/* Each day card gets an accent bar on the left via border-left and a
   subtle left-to-right gradient so the cards don't feel flat.
   The card is stretched to the full column width by the app. */
day {
  background-color: #e9f2fa;
  background-image: linear-gradient(90deg, #ffffff 0%, #e9f2fa 100%);
  border-radius: 14px;
  padding: 12px 14px;
  /* side margins give the drop shadow room so it is not clipped by the
     scroll viewport at the card edges */
  margin: 0 8px 8px 8px;
  border-left: 6px solid #3d72b4;
  border-top-left-radius: 16px; border-bottom-left-radius: 16px;
  color: #27405e;
  box-shadow: 0 2px 6px 0 #27405e;
}

day-name {
  font-weight: bold;
  font-size: 15px;
}

day-icon {
  font-size: 18px;
}

day-icon[icon=sun] { color: #f5a623; }

/* Hi/lo pair around the range bar. */
day-temp-hi {
  font-size: 15px;
  font-weight: bold;
}

day-temp-lo {
  font-size: 14px;
  color: #7d90a5;
}

/* The little temperature range bar between hi and lo. The track is a
   fixed-width slot, the fill is sized by the data (see the app). */
day-track {
  width: 46px;
  height: 5px;
  border-radius: 3px;
  background-color: #d5e3f0;
}

day-fill {
  border-radius: 3px;
  background-image: linear-gradient(90deg, #f5a623 0%, #e0524c 100%);
}

/* ===== Trails ======================================================== */

trail {
  background-color: white;
  border-radius: 16px;
  padding: 14px 16px;
  margin: 0 8px 12px 8px;
  color: #27405e;
  box-shadow: 0 2px 6px 0 #27405e;
}

/* The accent bar and the badge are driven by the "level" attribute
   of the widget (attr: {'level': '...'}). */
trail[level=easy]     { border-left: 6px solid #2e9e44; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }
trail[level=moderate] { border-left: 6px solid #f5a623; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }
trail[level=hard]     { border-left: 6px solid #e0524c; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }

badge {
  padding: 4px 12px;
  border-radius: 12px;
  font-size: 11px;
  font-weight: bold;
  letter-spacing: 1px;
  text-transform: uppercase;
  text-align: center;
}

/* Solid fills in the trail's accent color for strong contrast. */
badge[level=easy]     { background-color: #2e9e44; color: #ffffff; }
badge[level=moderate] { background-color: #f5a623; color: #4a2c00; }
badge[level=hard]     { background-color: #e0524c; color: #ffffff; }

trail-title {
  font-size: 16px;
  font-weight: bold;
}

trail-meta {
  color: #5c6f84;
  font-size: 13px;
  letter-spacing: 0.3px;
}

/* ===== Footer ======================================================= */

hr {
  border-top: 3px solid #3d72b4;
  margin: 24px 0 10px 0;
}

footer {
  color: #7d90a5;
  font-size: 12px;
  opacity: 0.85;
  text-align: center;
  padding-bottom: 12px;
  padding-top: 8px;
  border-top: 1px solid #d5e3f0;
}

/* ===== Responsive ==================================================== */

/* When the screen is narrow, shrink the headline and the temperature. */
@media screen AND (width <= 500px) {
  h1 {
    font-size: 24px;
  }
  temp {
    font-size: 48px;
  }
  .app {
    padding: 8px;
  }
}

''';

/// The stylesheet for the night look.
///
/// Same selectors as the day sheet - only the palette changes. This
/// shows that an app is themed by simply swapping the stylesheet.
const nightStylesheet = '''
* {
  font-family: Roboto;
}

.app {
  background-color: #0f172a;
  padding: 14px 0;
  --topo-line-color: #266ea8e8;
}

header {
  background-image: linear-gradient(135deg, #111b2e 0%, #23324d 100%);
  background-origin: border-box;
  background-clip: content-box, border-box;
  border-radius: 0 0 32px 32px;
  padding: 26px 18px 18px 18px;
  margin: 0 12px;
  color: #e2e8f0;
  box-shadow: 0 2px 6px 0 #000000;
}

h1 {
  font-size: 30px;
  font-weight: 300;
  letter-spacing: 2px;
  color: #e2e8f0;
  text-transform: uppercase;
  text-shadow: 0 2px 6px rgba(0, 0, 0, 0.8);
}

header-sub {
  color: rgba(226, 232, 240, 0.7);
  font-size: 13px;
  letter-spacing: 0.5px;
}

toggle {
  background-color: #f5b301;
  border-radius: 24px;
  padding: 10px 20px;
  color: #4a2c00;
  box-shadow: 0 4px 14px 0 #000000;
}

hero {
  background-image: radial-gradient(#2a4a72 0%, #0b1e33 75%);
  border-radius: 20px;
  padding: 26px 16px;
  margin: 14px 12px 18px 12px;
  text-align: center;
  color: #e2e8f0;
  box-shadow: 0 2px 6px 0 #000000;
}

temp {
  font-size: 64px;
  font-weight: bold;
  letter-spacing: 2px;
  text-shadow: 0 3px 8px rgba(0, 0, 0, 0.7);
}

condition {
  font-size: 20px;
  font-weight: bold;
}

place {
  color: rgba(226, 232, 240, 0.75);
  font-size: 13px;
  letter-spacing: 0.5px;
}

tile-row {
  margin: 0 8px;
  background-color: transparent;
}

tile {
  background-color: #1e293b;
  border-radius: 16px;
  padding: 14px 6px 10px 6px;
  margin: 0 5px;
  text-align: center;
  color: #e2e8f0;
  box-shadow: 0 2px 6px 0 #000000;
}

tile-icon {
  font-size: 26px;
}

tile-icon[icon=sun] { color: #f5a623; }

tile-value {
  font-size: 20px;
  font-weight: bold;
}

tile-label {
  font-size: 11px;
  text-transform: uppercase;
  letter-spacing: 1.5px;
  color: #8fa3b8;
}

/* display: block is required: an h2 without it resolves as inline
   (FssSpan) and would silently ignore margin and padding.
   background-color: transparent overrides the system default
   (surface/white) that every block would otherwise pick up. */
h2 {
  display: block;
  font-size: 24px;
  font-weight: bold;
  color: #cfe1f3;
  margin: 10px 0 0 0;
  padding: 12px 4px;
  text-align: center;
  background-color: transparent;
  text-shadow: 2px 2px 4px #0a1628;
}

day {
  background-color: #1e293b;
  background-image: linear-gradient(90deg, #24344d 0%, #1e293b 100%);
  border-radius: 14px;
  padding: 12px 14px;
  /* side margins give the drop shadow room so it is not clipped by the
     scroll viewport at the card edges */
  margin: 0 8px 8px 8px;
  border-left: 6px solid #6ea8e8;
  border-top-left-radius: 16px; border-bottom-left-radius: 16px;
  color: #e2e8f0;
  box-shadow: 0 2px 6px 0 #000000;
}

day-name {
  font-weight: bold;
  font-size: 15px;
}

day-icon {
  font-size: 18px;
}

day-icon[icon=sun] { color: #f5a623; }

day-temp-hi {
  font-size: 15px;
  font-weight: bold;
}

day-temp-lo {
  font-size: 14px;
  color: #8fa3b8;
}

day-track {
  width: 46px;
  height: 5px;
  border-radius: 3px;
  background-color: #2c3e50;
}

day-fill {
  border-radius: 3px;
  background-image: linear-gradient(90deg, #f5a623 0%, #e0524c 100%);
}

trail {
  background-color: #1e293b;
  border-radius: 16px;
  padding: 14px 16px;
  margin: 0 8px 12px 8px;
  color: #e2e8f0;
  box-shadow: 0 2px 6px 0 #000000;
}

trail[level=easy]     { border-left: 6px solid #4caf6d; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }
trail[level=moderate] { border-left: 6px solid #f5a623; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }
trail[level=hard]     { border-left: 6px solid #e0524c; border-top-left-radius: 18px; border-bottom-left-radius: 18px; }

badge {
  padding: 4px 12px;
  border-radius: 12px;
  font-size: 11px;
  font-weight: bold;
  letter-spacing: 1px;
  text-transform: uppercase;
  text-align: center;
}

/* Same solid accent fills as the day look - they pop on dark too. */
badge[level=easy]     { background-color: #2e9e44; color: #ffffff; }
badge[level=moderate] { background-color: #f5a623; color: #4a2c00; }
badge[level=hard]     { background-color: #e0524c; color: #ffffff; }

trail-title {
  font-size: 16px;
  font-weight: bold;
}

trail-meta {
  color: #8fa3b8;
  font-size: 13px;
  letter-spacing: 0.3px;
}

footer {
  color: #8fa3b8;
  font-size: 12px;
  opacity: 0.85;
  text-align: center;
  padding-bottom: 12px;
  padding-top: 8px;
  border-top: 1px solid #4a5f7a;
}

@media screen AND (width <= 500px) {
  h1 {
    font-size: 24px;
  }
  temp {
    font-size: 48px;
  }
  .app {
    padding: 8px;
  }
}
''';

/// Entry point
void main() {
  runApp(const BergblickApp());
}

/// A forecast day entry
class _Day {
  const _Day(this.name, this.icon, this.hi, this.lo);

  final String name;
  final String icon;
  final String hi;
  final String lo;
}

/// A trail with its difficulty level
class _Trail {
  const _Trail(this.name, this.meta, this.level, this.label, this.profile);

  final String name;
  final String meta;
  final String level;
  final String label;

  /// Elevation points (meters) from start to end of the trail, used to draw
  /// the background profile line.
  final List<double> profile;
}

/// The small alpine weather & trail overview app, fully themed via FSS.
class BergblickApp extends StatefulWidget {
  /// Constructor
  const BergblickApp({super.key});

  @override
  State<BergblickApp> createState() => _BergblickAppState();
}

class _BergblickAppState extends State<BergblickApp> {
  /// Whether the night stylesheet is currently active
  bool _night = false;

  // Sample data - in a real app this would come from a weather service.
  static const _days = [
    _Day('Fri', '☀️', '21°', '14°'),
    _Day('Sat', '⛅', '19°', '13°'),
    _Day('Sun', '⛅', '18°', '12°'),
    _Day('Mon', '🌧️', '15°', '10°'),
    _Day('Tue', '🌦️', '17°', '11°'),
    _Day('Wed', '☀️', '22°', '14°'),
    _Day('Thu', '☀️', '24°', '15°'),
  ];

  static const _trails = [
    _Trail(
      'Gipfelweg Nord',
      '14.2 km · 820 hm · 4 h · hut stop included',
      'easy',
      'Easy',
      // Steady, gentle climb to the summit.
      [
        850,
        875,
        905,
        940,
        975,
        1005,
        1035,
        1065,
        1095,
        1125,
        1160,
        1195,
        1230,
        1270,
        1310,
        1355,
        1405,
        1460,
        1520,
        1585,
        1650,
      ],
    ),
    _Trail(
      'Bachlauf-Panorama',
      '11.8 km · 640 hm · 4 h · riverside the whole way',
      'moderate',
      'Moderate',
      // Riverside meander with small climbs and dips.
      [
        430,
        455,
        445,
        480,
        470,
        505,
        495,
        530,
        545,
        535,
        570,
        555,
        590,
        610,
        600,
        635,
        625,
        660,
        690,
        715,
        740,
      ],
    ),
    _Trail(
      'Steinerner Grat',
      '9.6 km · 1,050 hm · 5 h · exposed sections, ropes',
      'hard',
      'Hard',
      // Dramatic ridge: peaks and saddles.
      [
        900,
        990,
        1090,
        1210,
        1340,
        1480,
        1620,
        1740,
        1660,
        1790,
        1950,
        2070,
        2120,
        1990,
        1860,
        1760,
        1850,
        1990,
        2080,
        1950,
        1880,
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bergblick',
      builder: (context, _) {
        // On every toggle the stylesheet changes, so the theme is
        // (re)built from the currently selected stylesheet.
        return FssTheme.withAppDefaults(
          context: context,
          stylesheet: _night ? nightStylesheet : dayStylesheet,
          child: Fss.div(
            clazz: 'app',
            builder: (context, styles) => Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _TopoPatternPainter(
                        lineColor: styles.getColor('--topo-line-color') ??
                            const Color(0x403d72b4),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildHeader(),
                      _buildHero(),
                      _buildTiles(),
                      _buildForecast(),
                      _buildTrails(),
                      _buildFooter(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Top bar with the app title and the theme toggle
  Widget _buildHeader() {
    return Fss.block(
      fssType: 'header',
      builder: (context, styles) => Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Fss<h1>(c: 'Bergblick'),
                Fss.span(
                  'Alpine weather · Friday, 12 July',
                  fssType: 'header-sub',
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _night = !_night),
            // Fss.styled only resolves the styles and hands them to the
            // builder. So we apply them here manually to build the chip.
            child: Fss.styled(
              fssType: 'toggle',
              builder: (context, styles) {
                final shadow = styles.boxShadow;
                return Container(
                  padding: styles.padding,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: styles.backgroundColor,
                    borderRadius: styles.borderRadius,
                    boxShadow: shadow == null ? null : [shadow],
                  ),
                  child: Fss.span(_night ? '☀  Day' : '☾  Night'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The hero card with the current weather.
  ///
  /// A [FssBlock] paints the card chrome (gradient, radius, shadow, padding)
  /// while the builder creates the content inside it.
  Widget _buildHero() {
    return Fss.block(
      fssType: 'hero',
      builder: (context, styles) => Column(
        children: [
          Fss.span('21°', fssType: 'temp'),
          Fss.span('Clear sky, mountain breeze', fssType: 'condition'),
          const SizedBox(height: 6),
          Fss.span('Bergheim · 1,180 m above sea level', fssType: 'place'),
        ],
      ),
    );
  }

  /// Three small stat cards in one row
  Widget _buildTiles() {
    return Fss.block(
      fssType: 'tile-row',
      child: Row(
        children: [
          _tile('💧', '68 %', 'Humidity'),
          _tile('🌬️', '12 km/h', 'Wind'),
          _tile('☀️', '5 of 10', 'UV Index'),
        ],
      ),
    );
  }

  Widget _tile(String icon, String value, String label) => Expanded(
        child: Fss.block(
          fssType: 'tile',
          builder: (context, styles) => Column(
            children: [
              Fss.span(
                icon,
                fssType: 'tile-icon',
                attr: {'icon': _iconKind(icon)},
              ),
              Fss.span(value, fssType: 'tile-value'),
              const SizedBox(height: 2),
              Fss.span(label, fssType: 'tile-label'),
            ],
          ),
        ),
      );

  /// The seven day forecast.
  ///
  /// The inner Column stretches its children, so each day card gets the
  /// full available width and the row inside can use a Spacer to push the
  /// temperatures and the range bar to the right edge.
  Widget _buildForecast() {
    return Column(
      children: [
        Fss<h2>(c: 'Forecast'),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _days.map(_buildDayRow).toList(),
        ),
      ],
    );
  }

  /// One stretched forecast row for a single day.
  Widget _buildDayRow(_Day day) {
    return Fss.block(
      fssType: 'day',
      builder: (context, styles) => Row(
        children: [
          SizedBox(
            width: 36,
            child: Fss.span(day.name, fssType: 'day-name'),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 28,
            child: Fss.span(
              day.icon,
              fssType: 'day-icon',
              attr: {'icon': _iconKind(day.icon)},
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 30,
            child: Align(
              alignment: Alignment.centerRight,
              child: Fss.span(day.hi, fssType: 'day-temp-hi'),
            ),
          ),
          const SizedBox(width: 8),
          _buildRangeBar(day),
          const SizedBox(width: 8),
          SizedBox(
            width: 30,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Fss.span(day.lo, fssType: 'day-temp-lo'),
            ),
          ),
        ],
      ),
    );
  }

  /// A little temperature range bar between the hi and the lo.
  ///
  /// All chrome (track width/height, radius, gradient) comes from the
  /// stylesheet; only the data-driven fill fraction is computed here.
  Widget _buildRangeBar(_Day day) {
    return Fss.block(
      fssType: 'day-track',
      builder: (context, styles) => FractionallySizedBox(
        widthFactor: _weekFraction(day),
        alignment: Alignment.centerLeft,
        child: Fss.block(
          fssType: 'day-fill',
          builder: (context, fillStyles) =>
              SizedBox(height: styles.height ?? 5),
        ),
      ),
    );
  }

  /// Where the day's high sits within the week's overall temperature
  /// span, mapped to a fill fraction between 0.08 and 0.98 so the bar
  /// never looks empty or overflows its rounded caps.
  static double _weekFraction(_Day day) {
    final min = _days.map((d) => _tempValue(d.lo)).reduce(math.min);
    final max = _days.map((d) => _tempValue(d.hi)).reduce(math.max);
    final t = (_tempValue(day.hi) - min) / (max - min);
    return 0.08 + t * 0.90;
  }

  /// Extracts the numeric value from a label like "-21°".
  static int _tempValue(String label) =>
      int.parse(RegExp(r'^-?\d+').firstMatch(label)!.group(0)!);

  /// Maps an icon emoji to a CSS-safe identifier used in attribute
  /// selectors, e.g. `day-icon[icon=sun]`.
  static String _iconKind(String icon) =>
      icon.startsWith('☀') ? 'sun' : 'other';

  /// The trail cards with their difficulty badges
  Widget _buildTrails() {
    return Column(
      children: [
        Fss<h2>(c: 'Trails this weekend'),
        ..._trails.map(
          (trail) => Fss.block(
            fssType: 'trail',
            attr: {'level': trail.level},
            builder: (context, styles) {
              final accent = styles.ruleBlock.getBorderSide('left');
              return Stack(
                children: [
                  // Data-driven elevation profile behind the content. The
                  // line and fill use the trail's level accent (resolved
                  // from the stylesheet border-left), so the day/night
                  // variants come from the CSS, not from Dart.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrailProfilePainter(
                        profile: trail.profile,
                        color: accent.style == BorderStyle.none
                            ? const Color(0xFF3d72b4)
                            : accent.color,
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Fss.span(trail.name, fssType: 'trail-title'),
                          ),
                          const SizedBox(width: 8),
                          // The badge is a small block whose color is resolved
                          // from the "level" attribute in the stylesheet.
                          Fss.block(
                            fssType: 'badge',
                            attr: {'level': trail.level},
                            builder: (context, styles) => Fss.span(trail.label),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Fss.span(trail.meta, fssType: 'trail-meta'),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// A styled hr plus a caption line
  Widget _buildFooter() {
    return Column(
      children: [
        Fss.hr(),
        Fss.span(
          'Bergblick · themed entirely with FSS stylesheets',
          fssType: 'footer',
        ),
      ],
    );
  }
}

/// A data-driven elevation profile painted behind the trail tile content.
///
/// The line and the gradient fill are drawn in the trail's level accent
/// color, so day/night variants come from the stylesheet (resolved
/// border-left), not from hardcoded colors here.
class _TrailProfilePainter extends CustomPainter {
  /// Constructor
  const _TrailProfilePainter({required this.profile, required this.color});

  /// Elevation points (meters) from start to end of the trail.
  final List<double> profile;

  /// Accent color for the profile line and fill.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (profile.length < 2) {
      return;
    }

    final lo = profile.reduce(math.min);
    final hi = profile.reduce(math.max);
    final span = (hi - lo).clamp(1.0, double.infinity);

    // The profile lives in the lower part of the tile, leaving the title
    // row mostly free of the line.
    const bandTopFraction = 0.30;
    final bandTop = size.height * bandTopFraction;
    final bandHeight = size.height - bandTop;

    final points = List.generate(
      profile.length,
      (index) => Offset(
        (index / (profile.length - 1)) * size.width,
        bandTop + (1 - (profile[index] - lo) / span) * bandHeight,
      ),
    );

    // The profile polyline. Stroked on its own as a clean line.
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }

    // The filled area under the line, closed down to the tile bottom.
    // This must be its own path – reusing [line] via cascade would append
    // the closing edges to it and the stroke below would outline the
    // whole shape (heavy lines on bottom and right).
    final area = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      area.lineTo(point.dx, point.dy);
    }
    area
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.30),
            color.withValues(alpha: 0.08),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_TrailProfilePainter oldDelegate) =>
      oldDelegate.profile != profile || oldDelegate.color != color;
}

/// Paints a subtle topographic contour-line background pattern.
class _TopoPatternPainter extends CustomPainter {
  const _TopoPatternPainter({
    required this.lineColor,
  });

  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = lineColor;

    const numLines = 10;
    for (int i = 0; i < numLines; i++) {
      final baseY = size.height * (0.06 + 0.095 * i);
      final path = Path();
      var first = true;
      for (double x = 0; x <= size.width; x += 6.0) {
        final t = x / size.width;
        final y = baseY +
            30.0 * math.sin(t * 4.0 * math.pi + i * 1.3) +
            14.0 * math.sin(t * 7.0 * math.pi + i * 0.7) +
            7.0 * math.sin(t * 11.0 * math.pi + i * 2.1);
        if (first) {
          path.moveTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopoPatternPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

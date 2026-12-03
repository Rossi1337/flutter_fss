## 2.0.0-alpha1

Complete internal restructuring. Adding support for more CSS attributes and fixing many issues.

* The generated CSS coverage matrix (`docs/CSS_COVERAGE.md`) now reports a
  **design-scope** metric in addition to overall coverage: because FSS is a
  styling engine (not a layout engine), the matrix also measures coverage over
  the styling-relevant properties, excluding out-of-scope feature areas
  (flex/grid, positioning, animation, scroll, masking, SVG, …). The missing
  list is now the styling roadmap (in-scope only).
* Renamed two non-standard property names to their standard CSS names:
  `accent_color` is now `accent-color` and `quote` is now `quotes`.
* Added support for the CSS value functions `calc()`, `min()`, `max()` and
  `clamp()` for length values. They can be used everywhere a size is
  accepted (width/height, margin, padding, border width, font-size,
  shadows, transforms, media queries), also mixed with `var()` references.
  `%` operands are not supported yet.
* Reimplemented the stylesheet parser as a character based tokenizer.
  Any layout is now supported: multi line pretty styles as well as
  minified single line files. Declarations no longer need to be
  one per line and values containing ":" (like `url(http://...)`)
  work correctly. `!important` flags and vendor prefixes like
  `-webkit-` are tolerated.
* The parser is more robust. Unknown properties, invalid declarations
  and unsupported selectors are no longer fatal by default. They are
  skipped and reported via the new `parseWarnings` list of
  `FlutterStyleSheet` (or the `warnings` parameter of `parseStylesheet`).
  Pass `strict: true` to get the legacy throwing behaviour back.
  Structural errors like unbalanced brackets are always reported and
  now carry line and column information.
* Added the `FssTheme.fromStylesheet` constructor that takes an already
  parsed `FlutterStyleSheet` instead of a string. Build the stylesheet
  once and reuse the same instance on every rebuild to avoid re-parsing
  the stylesheet and to keep resolved styles alive.
* `FssTheme` now only rebuilds its fss widget subtree when the stylesheet
  instance actually changed instead of on every rebuild.
* Performance: resolved property values are now memoized per rule block
  (`get`, `getSize`, `getColor` and the composite getters like `textStyle`,
  `margin`, `border`, ...). Property lookup by name is O(1) now.
* Performance: `FssParent` now only marks its dependents dirty when the
  resolved styles actually changed (value equality on `FssRuleBlock`).
  Rebuilding an fss widget no longer cascades rebuilds through the whole
  fss subtree when the styles are unchanged.

## 1.0.0

* Added support for vw, vh, vmin, vmax sizing
* More docu
* More tests
* Minor code cleanup
* Bumped version to 1.0 

## 0.1.1

* Added example for pub.dev
* Fixed some small issues when resolving by ID with different case.  

## 0.1.0

* Initial version. Covers already many features of CSS and is ready to be used.  


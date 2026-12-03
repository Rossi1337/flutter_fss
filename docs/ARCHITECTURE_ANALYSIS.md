# FSS — Architecture Analysis & CSS Support Assessment

> Analysis of the `fss` package (Flutter Style Sheets) — version `2.0.0-alpha.1`.
> Purpose: document the overall architecture, identify where it could be improved,
> and assess how complete the CSS support is today and what the major gaps are.

---

## 1. What the project is

`fss` is a Flutter package that lets you describe the *look* of your UI in a
CSS-like stylesheet string (loaded inline or from an asset) instead of in Dart
code. A stylesheet is installed into the tree via an `InheritedWidget`
(`FssTheme`). Special "styleable" widgets (`Fss.div`, `Fss.span`, `Fss.box`,
`Fss.styled`, …) resolve the matching rules for themselves and build the
Flutter widgets from the resolved properties.

The guiding split is: **layout is done in Flutter, styling is done in the
stylesheet.** FSS deliberately does *not* try to reproduce CSS layout
model (flex/grid/float/positioning); it focuses on visual styling
(colors, fonts, borders, backgrounds, shadows, spacing, transforms).

---

## 2. Architecture overview

The code lives under `lib/src/` in four logical layers. A typical "flow" is:

```
 .fss stylesheet string
        │  parseStylesheet()
        ▼
  ┌─────────────┐   tokens/rules    ┌──────────────────┐
  │  PARSER     │──────────────────▶│   MODEL          │
  │ fss_parser  │  FssRule/Selector │ stylesheet,      │
  │ (tokenizer) │                   │ selector,       │
  └─────────────┘                   │ rule_block      │
        │  property values           └──────────────────┘
        │                                          │  resolveStyles()
        │                                          │  (specificity + cascade
        │                                          │   merge + inheritance)
        │                                          ▼
        │                                  ┌──────────────────┐
        └──────────────────────────────────▶│  STYLEABLE WIDGETS │
                                            │ FssWidget/FssBlock/ │
                                            │ FssSpan/FssList     │
                                            └──────────────────┘
                                                    │ buildContent()
                                                    ▼
                                          Flutter widgets
                                          (Container, Text, …)
```

### 2.1 Layers and modules

| Layer | Key files | Responsibility |
|-------|-----------|----------------|
| **Parser** | `parser/fss_parser.dart` (≈429 LOC), `parser/fss_declaration_parser.dart`, `parser/fss_text_value_parser.dart`, `parser/fss_background_value_parser.dart`, `parser/fss_border_value_parser.dart`, `parser/fss_content_parser.dart` | Character-based tokenizer. Reads the stylesheet text, strips comments, finds `{ }` blocks, splits `@media` groups, `selector { decls }` rules, `prop: value;` declarations, then dispatches each declaration to a property parser. Produces a flat `List<FssRule>`. The declaration dispatch and shorthand splitters (`parseFssRule`, typed `ShorthandParser` registry, `parseFont`, `parseBorderRadius`, `parseBoxValues`, `splitShortHand`, `splitValues`) live in `fss_declaration_parser.dart`; free functions that parse property *values* (`parseSizeDef`, `parseColorDef`, text/background/border/content values) live in the per-domain value-parser modules. |
| **Model** | `parser/fss_rule.dart`, `fss_selector.dart`, `fss_rule_block.dart`, `fss_computed_style.dart`, `fss_property.dart`, `fss_property_value.dart`, `fss_size.dart`, `fss_color.dart`, `fss_angle.dart`, `fss_media_rule.dart`, `fss_media_selector.dart`, `fss_type.dart`, `fss_rule_match.dart` | Data model: `FssRule` = (selector, properties). `FssSelector` = type/id/classes/attribute-conditions + `getSpecificity`. `FssProperty` is an enum of the ~93 supported properties with name + initial value + `inherited` flag. `FssRuleBlock` = a resolved set of properties **plus** all the logic to turn those properties into Flutter objects (computed getters). |
| **Resolution / cascade** | `parser/fss_stylesheet.dart` (`FlutterStyleSheet`) | Stores the rule list + system defaults. `resolveStyles()` is the heart: gathers `@media` sub-rules, computes specificity of every selector against the target (type/id/classes/attributes), sorts by specificity, then **merges** all matched property sets over `systemDefaults` and the **parent** block (inheritance), and injects `--fss-screen-width/height`. |
| **Widgets** | `widgets/fss_widget.dart` (abstract `FssWidget`), `fss_block.dart` (`FssBlock` → `Container`+`BoxDecoration`), `fss_span.dart` (`FssSpan` → `Text`+`TextStyle`), `fss_list.dart` (`FssList`/`FssListItem`), `fss_parent.dart` (`FssParent` → carries inherited `FssRuleBlock` down the tree), `fss_theme.dart` (`FssTheme` → `InheritedWidget`), `fss_html.dart` (tag marker classes), `fss_widget_builder.dart`, `src/fss.dart` (the public `Fss` factory). | `FssWidget.build()` calls `resolveApplicableStyles(context…)` (a context extension) and wraps its output in an `FssParent` so children can inherit. Concrete widgets map the resolved `FssRuleBlock` onto Flutter widgets. |
| **Material bridge** | `material/material_bridge.dart`, `material/material_theme_builder.dart`, `default/fss_html_css.dart` | `getSystemDefaults(context)` / `getSystemDefaultRules(context)` translate the surrounding Material `Theme` into FSS default values and `--mat-*` variables, so `FssTheme.withAppDefaults` produces sensible defaults. `fss_html_css.dart` ships a small built-in default stylesheet. |

### 2.2 Style resolution (the "engine")

Resolution is not a full CSS cascade; it is a **specificity-sort + merge** model:

1. Expand `@media` rules whose media query matches the current `MediaQuery`.
2. For every rule, compute `FssSpecificity` (ids ≫ classes/attrs ≫ types).
3. Sort matched rules by specificity (stable by source order via `ruleNo`).
4. Start from `systemDefaults` and the **parent** `FssRuleBlock` (inheritance).
5. `merge()` each matched rule's properties in order (last wins per key).
6. `FssRuleBlock.get/…` lazily resolves `var()` references and falls back to
   the parent/initial value, and **memoizes** computed values per block.

### 2.3 Public API surface

Everything under `lib/src` that is listed in `lib/fss.dart` is exported, which
includes *internal parser/model classes* (`FssSelector`, `FssSpecificity`,
`parseStylesheet`, `FssRuleBlock`, `FssPropertyValue`, …) alongside the
user-facing `Fss`, `FssTheme`, `FssBlock`, `FssSpan`, `FssList`, `FssParent`.
`resolveApplicableStyles(context)` is the programmatic escape hatch.

---

## 3. Overall architecture improvements

The design is clean at the top (clear layering, a single resolution entry point,
a small set of widgets). The main smells are **two oversized god-files** and a
**conflation of "data" with "computation"**. Ordered roughly by impact:

### 3.1 Split `fss_rule_block.dart` (≈1231 LOC) into model vs. computed-style ~~(done)~~

> **Status (done):** `FssRuleBlock` is now the property store + var
> resolution; all "properties → Flutter object" logic lives in
> `FssComputedStyle` and the per-domain `fss_*_parser.dart` classes.
Right now `FssRuleBlock` is simultaneously:
- a **data holder** (the `Map<String, FssPropertyValue> _properties`,
  `update`, `merge`, `get/getSize/getColor`),
- a **var()/inheritance resolver**,
- and a **paint/computation engine** (`textStyle`, `border`, `borderRadius`,
  `boxShadow`, `backgroundGradient`/`_parseLinearGradient`/`_parseRadialGradient`/
  `_parseSweepGradient`, `transformMatrix`, `padding`, `margin`, `constraints`,
  text-transform + `transformText` + `content`/`quotes` handling).

Recommendation:
- Keep `FssRuleBlock` as a near-pure property store + var resolution.
- Move every "turn properties into a Flutter object" getter into a separate
  `FssComputedStyle` (or per-domain resolvers: `FontResolver`,
  `BorderResolver`, `BackgroundResolver`, `ShadowResolver`). Widgets would ask
  the computed-style object for a `TextStyle`/`BoxDecoration` rather than the
  raw block.
- This makes the painting logic unit-testable without a widget and removes the
  memoization `reset()` coupling.

### 3.2 Split `fss_parser.dart` (≈1325 LOC) — one module per property ~~(done)~~

> **Status (done):** `fss_parser.dart` is now the scanner only
> (`parseStylesheet`, `_FssParser`, comment stripping, top-level
> splitting). Declaration dispatch + shorthands live in
> `fss_declaration_parser.dart` with a typed `ShorthandParser` registry;
> pure value parsers were moved into per-domain modules, and gradient
> parsing was relocated into the parser layer.

The file mixes the **tokenizer/scanner** (top of file, well-factored private
`_FssParser` class) with a **kitchen-sink of value parsers** (font shorthand,
border shorthand, background-size, gradients, quotes, list-style, angle, …)
driven by the `_shorthandParsers` map + a big `parseFssRule` dispatch.

Recommendation:
- Extract a `lib/src/parser/parsers/` directory with one file per concern:
  `font_parser.dart`, `border_parser.dart`, `background_parser.dart`,
  `gradient_parser.dart`, `box_values.dart`, `content_parser.dart`, …
- Introduce a small `PropertyParser` registry abstraction so adding a property
  is "register one parser", not "edit a 1300-line file".
- **Move the gradient parsing** (currently inside `fss_rule_block.dart`) next
  to the other value parsers — right now gradient parsing is split across two
  files, which is confusing.

### 3.3 Break the `FssProperty` ⇄ `FssRuleBlock` circular import ~~(done)~~

> **Status (done):** as a consequence of 3.1/3.2 the import graph is
> acyclic: `fss_parser → fss_declaration_parser → fss_rule_block →`
> value parsers. Neither `fss_rule_block` nor `fss_property` imports back
> into the parser/declaration layer.

`fss_property.dart` imports `fss_rule_block.dart` and `fss_rule_block.dart`
imports `fss_property.dart`. It compiles in Dart, but it signals a layering
smell (an enum of "what properties exist" should not need the resolver type).
If computed-style is extracted (3.1), `FssProperty` can depend only on
`FssPropertyValue`/`FssSize`/`FssColor`.

### 3.4 Model the cascade more explicitly
Today the cascade is "sort by specificity, then merge last-wins". There is no
per-property origin / `!important` handling beyond silently *stripping* the
`!important` flag in the tokenizer, and no concept of "declaration layers".
`PLAN.md` item 10 (`update()` merge semantics) is on hold for this reason.
Worth deciding and documenting one explicit cascade model (and optionally a
`bool merge`/`Cascade` param) so behavior is predictable.

### 3.5 Public API hygiene
The barrel file exports internal parser/model types. For a stable 2.0 API it
is worth distinguishing:
- **Public** (`Fss`, `FssTheme`, `FssBlock`, `FssSpan`, `FssList`,
  `FssParent`, `Fss.styled`, `resolveApplicableStyles`),
- **`@visibleForTesting` / internal** (selectors, specificities, raw rule
  model, parser internals).
This frees the internals to change without breaking semver for downstream apps.

### 3.6 Testing & coverage gaps
- `test/fss_parser_test.dart` (≈1741 LOC, ~158 tests) is strong for the parser.
- `test/fss_theme_test.dart` (≈126 LOC) is thin.
- There are **no widget/golden tests** for `FssBlock`/`FssSpan`/`FssList`
  rendering, no tests for `var()` inheritance end-to-end, gradients, or the
  Material bridge. Given `FssRuleBlock` is where most rendering decisions are
  made, golden tests per widget would guard the CSS-parity claims in the README.

### 3.7 Smaller / nice-to-have
- **Error surfacing:** `parseWarnings` is collected but not surfaced anywhere in
  the UI / devtools. A debug banner or `debugShowCheckedModeBanner`-style
  widget (or exposing it via a diagnostics tree) would help users.
- **Percentages** are unsupported in general (only in gradients). A
  `FssSize` that can carry a "fraction of available space" resolved at layout
  time would close a big usability gap.
- **`FssRuleBlock` memoization** is manual (`reset()`). An immutable
  "resolved once per (block, parent, mediaCrea)" computed-style object would make
  the memoization automatic and thread/`const`-friendly.
- **Multiple stylesheet sources:** resolution merges one `FlutterStyleSheet`;
  supporting a *list* of sheets (app-level + per-screen) with proper order
  would model real CSS cascade ordering better.
- **CI:** `.github/workflows` has no build/test workflow committed in-repo;
  adding `flutter analyze` + `flutter test` + a coverage gate would protect the
  alpha.

---

## 4. CSS support assessment

### 4.1 How good is it overall?

**For its stated scope (visual styling, not layout) the coverage is strong and
well above what most "theming" packages offer.** It is genuinely CSS-flavored:
selector model + specificity, a real tokenizer, variables with `var()` and
inheritance, media queries, full border/radius/box-shadow model, gradients
(incl. sweep), and a Material bridge for sensible defaults. The recent
`2.0.0-alpha` rework (character tokenizer, lenient parsing + warnings,
memoization) also makes it *more robust* than a typical CSS subset.

Roughly: **a solid, mature "CSS-look-and-feel" layer** — you can write most
visual styling the way you'd write CSS and get predictable results. Where it
falls off is (a) selectors beyond the flat set, (b) anything layout/position
related, and (c) a handful of everyday value types and properties.

### 4.2 What works well (supported)

- **Selectors:** `*`, `element`, `.class`, `.c1.c2`, `#id`, `element.class`,
  comma lists, and **attribute selectors** `[attr]`, `[attr=v]` (plus `= ~= ^=
  $= *= |=`). Case-insensitive.
- **Specificity + cascade order** (ids ≫ classes/attrs ≫ types, stable source
  order), **inheritance** through the `FssParent` chain (ignores non-FSS
  widgets — a deliberate, documented Flutter-specific choice).
- **Variables:** `--x: value`, `var(--x)`, inherited/redefinable, plus injected
  `--fss-screen-width/-height` and Material `--mat-*` variables.
- **Colors:** hex (incl. 8-digit alpha), `rgb()/rgba()`, `hsl()/hsla()`, named
  colors, `currentcolor`.
- **Sizing units:** `px`, `rem`, `em`, `in`, `vw`, `vh`, `vmin`, `vmax`,
  percentages (gradients only).
- **Box:** `margin`/`padding` (4-value shorthands + block/inline variants),
  `width`/`height`, `min/max-*`, `border` (all longhands + `border-radius`
  incl. **elliptical** `h/v` per corner and the `/` shorthand),
  `box-shadow`, `border` styles.
- **Background:** `background-color`, single `background-image` (url or
  gradient), `background-position`, `background-repeat`, `background-size`
  (2-value → nearest `BoxFit`).
- **Gradients:** `linear-gradient`, `radial-gradient`, `sweep-gradient` with
  implicit-stop interpolation.
- **Text:** `color`, `font` shorthand, `font-family/size/weight/style`,
  `text-align`, `text-decoration*`, `text-shadow`, `text-stroke`,
  `letter-spacing`, `word-spacing`, `line-height`, `text-transform`,
  `text-overflow`, `white-space`, `vertical-align`, `direction`,
  `list-style-type/image`.
- **Misc:** `transform` (matrices, degrees), `visibility`, `content` +
  `quotes` (open/close-quote with nesting), dashed borders (`-fss-…` proprietary).
- **Media queries:** `@media` with width/height conditions (subset).

### 4.3 Major gaps (by importance)

**A. Selectors — the biggest functional gap**
- No **combinators**: no descendant (`A B`), child (`A > B`), adjacent
  (`A + B`), sibling (`A ~ B`).
- No **pseudo-classes**: `:hover`, `:active`, `:focus`, `:disabled`,
  `:nth-child`, etc. (state/interaction styling is impossible from the sheet —
  you must drive it from Dart.)
- No **pseudo-elements** as real boxes: `::before`/`::after` are not modeled as
  separate generated elements (only `content`/`quotes` text substitution works).
- No `:not()`, `:is()`, `:has()`.

**B. Layout & positioning — intentionally out of scope, but it bites**
- No `display` beyond the de-facto block/inline split (no `inline-block`,
  `flex`, `grid`, `none` semantics, `table`, etc.).
- No `position` (relative/absolute/fixed/sticky) → no overlays, no `z-index`.
- No `float`, no `top/right/bottom/left` offsets, no `gap`/`flex-*`/`grid-*`.
- No real **percentage sizing** → hard to build responsive proportions.
  (Consequence: you *must* use Flutter layout widgets around FSS blocks;
  FSS cannot, on its own, describe a screen's structure.)
- **`min-*`/`max-*` are forwarded as child constraints**: `FssBlock` passes the
  rule's `constraints` straight to its `Container`'s child. An unset maximum
  means "unbounded" there (like CSS), so e.g. `min-height: 100vh` on a block
  whose child is a `SingleChildScrollView` hands the scroll view unbounded
  width → flex children (`Expanded`/`Spacer`) crash. Do not put scrollables
  (or any flexy layout) directly inside a block that defines `min-*`/`max-*`.

**C. Everyday CSS value types / properties that are missing**
- **`opacity`** — *not present at all* (surprising omission for a styling
  layer; you can fake it via `rgba` backgrounds but not for text/content).
- **`cursor`** — not present (minor on Flutter, but expected for parity).
- ~~**`calc()`, `min()`, `max()`, `clamp()`**~~ → **DONE** (first pass):
  supported via `fss_value_function.dart` (tokenizing recursive-descent
  evaluator) and wired into `FssSize.parse(def, {base})`, so every size
  path (width/height, margin, padding, border width, font-size, shadows,
  transforms, media queries) accepts the functions, including
  `calc(var(--x) + 10px)`. `em`/`rem`/`vw`/`vh` resolve against the
  usual `FssBase`. **`%` operands are not supported yet** (explicit
  `FssParseException`; marker test in `test/fss_calc_test.dart`).
  See the open decision below for complexity/perf assessment.

#### Open decision: `%` support (value functions and in general)

Status: **open** – may stay a documented limitation. Today `%` is not
a half-state: `FssSize.getPixelSize()` has no `'%'` case, so
`width: 50%` already throws on access (except the unrelated
`opacity: 50%`, `rgba()` alpha and gradient stops, which have their
own paths).

**Why it is more than "one more unit"** – CSS `%` is *parent-relative*
and only knowable at **layout time**, while FSS resolution is static and
memoized (`FssRuleBlock.getSize()` → `FssBase` → `double?`, cached in
`_sizeCache`/`FssComputedStyle`, with value-equality driving
rebuild suppression in `FssParent`). Parent size does not exist at
resolve time. Also note: `font-size: %` is the one outlier – it is
relative to the *parent's font size* and therefore **statically
resolvable today**, just like `em`.

Complexity per area (math is cheap; the API split is the cost):

| Area | Effort | Notes |
|---|---|---|
| `font-size: %` | S | Statically resolvable, no layout impact. Immediate win. |
| `width`/`height: %` | M | Wrap the `FssBlock` `Container` in `FractionallySizedBox`. O(1) per layout. |
| `calc(50% - 10px)` (width/height) | M | Own `SingleChildLayoutDelegate` (`f * constraint − x`). O(1). |
| `margin`/`padding: %` | M–L | No Flutter building block; needs a `RenderBox` (analogous to `RenderPadding`) computing the fraction of the *incoming constraint width* (CSS: even vertical margins reference the parent **width**). Also must decide the CSS rule "`%` height with `auto` parent height = auto". |
| `border-radius: %` | L (defer) | Relative to the **own** box → size only known at paint time; `BoxDecoration.borderRadius` is static. |

The two real costs, in both cases larger than the evaluation itself:
1. **API split**: `getSize()`/`width`/`height` currently return
   `double?` (already resolved). `%` cannot be resolved statically, so
   the unit has to flow through un-resolved (e.g. `FssSize? getSizeRaw()`)
   and the widget layer (`FssBlock`) needs two consumption paths
   (`double` as today vs `%` → layout wrapper). Touches
   `FssComputedStyle`, `FssRuleBlock`, both widget files – but the
   *resolution* layer stays memoized.
2. **Test infrastructure**: width/margin `%` needs widget tests with
   real constraints (the widget/golden test lane that roadmap item 5
   still lists as open), not just parser tests.

**Performance impact** – keeping `%` consumption strictly in the layout
layer (never resolving layout sizes back into the rule block, which
would create a layout → resolve → rebuild feedback loop):
- Steady state (no resize): ≈ 0 – layout does not re-run, painting
  unchanged.
- `font-size: %`: one multiply at resolve time, memoized like every
  other size. Negligible.
- width/height `%`: one extra `RenderProxyBox`/delegate **only for
  affected widgets**, O(1) per layout pass, no repaint cost. Avoid
  `LayoutBuilder`-style approaches – they re-run the builder on every
  constraint change and are the only variant with real rebuild cost on
  resize.
- Rebuild suppression in `FssParent` is *not* broken: it is based on
  value equality of rule blocks, which is independent of *how* a `%`
  style is rendered.
- Footprint: "one multiplication per `%` property, per layout pass".

**Recommended staging** (each step independently shippable): 1)
`font-size: %` (static, S); 2) `width/height` + `calc(f% ± xpx)` via
`FractionallySizedBox`/delegate (M); 3) `margin`/`padding` `%` via own
RenderBox (M–L); 4) `border-radius` `%` only if actually requested.
Alternative: keep `%` as a **documented limitation** (like layout &
positioning) – the explicit exception message + marker test already
make that state honest.
- No `aspect-ratio`, no `gap`, no `filter`, no `backdrop-filter`, no `mix-blend-mode`.
- **`box-shadow` shorthand without spread** — only the full 5-value form
  `offset-x offset-y blur spread color` parses. The common CSS shorthand that
  omits the spread (e.g. `0 6px 14px rgba(0,0,0,.35)`) fails in strict mode
  because the 4th token is read as the spread *size*. Write the spread
  explicitly (`… 0 rgba(…)`) until the parser detects a color token there
  (see `TODO` in `fss_rule_block.dart::_parseBoxShadow`).
- No **animations / transitions** (`transition`, `animation`, `@keyframes`).
  These are core CSS motion; Flutter usually handles them separately, so this is
  a "documented limitation" more than a bug, but it is a visible parity gap.

**D. Background / content completeness**
- **Multiple background images** are *not* supported (Flutter `BoxDecoration`
  takes one image) — see `PLAN.md` item 12 (dropped).
- `content: url()` / `attr()` are limited to text/quote substitution.
- `background-size` 2-value is an **approximation** (mapped to nearest
  `BoxFit`), not exact independent x/y.

**E. Cascade / spec fidelity**
- No **declaration layers** (`@layer`), no origin ordering.
- `!important` is *stripped* rather than actually affecting precedence.
- Inheritance is "nearest FSS ancestor" rather than the full CSS model
  (deliberate, but a difference).
- `update()` merge semantics are still **undefined** (PLAN item 10 on hold).

**F. Robustness / developer experience**
- Parse **warnings are not surfaced** anywhere (they're only in a list).
- No golden/widget test coverage of the rendering path (the CSS-parity
  claims are largely unguarded by tests).
- No committed CI in-repo.

### 4.4 One-line verdict per area

| Area | Status |
|------|--------|
| Selector model | **Good** for flat selectors; **missing** combinators, pseudo-classes/elements |
| Cascade & inheritance | **Good enough**; model could be made explicit; no layers/`!important` |
| Colors & sizing | **Strong** |
| Box / borders / radius | **Strong** (incl. elliptical radius) |
| Backgrounds & gradients | **Strong** for single layer; **missing** multi-layer, exact 2-value sizing |
| Typography | **Strong** |
| Layout & positioning | **Out of scope / missing** (by design) |
| Motion (transitions/animations) | **Missing** |
| Interaction (hover/focus) | **Missing** (no pseudo-classes) |
| Everyday extras (`opacity`, `calc`, `cursor`) | `opacity` + `calc()/min()/max()/clamp()` done (no `%` yet); `cursor` missing |

---

## 5. Suggested prioritized roadmap

1. ~~**Refactor `FssRuleBlock`**~~ → **DONE**: extracted `FssComputedStyle`
   plus per-domain parsers (`fss_border_parser`, `fss_gradient_parser`,
   `fss_shadow_parser`, `fss_transform_parser`, `fss_text_style_parser`,
   `fss_background_image_parser`).
2. ~~**Split `fss_parser.dart`**~~ → **DONE**: scanner (`fss_parser.dart`,
   429 LOC), declaration layer + `ShorthandParser` shorthand registry
   (`fss_declaration_parser.dart`) and per-domain value parsers
   (`fss_text_value_parser`, `fss_background_value_parser`,
   `fss_border_value_parser`, `fss_content_parser`, plus size/color/gradient
   additions) in dedicated modules. Gradient parsing now lives next to the
   other value parsers in the parser layer.
3. **Add the cheap, high-value missing properties**: ~~`opacity`~~ (DONE),
   ~~`calc()`/`min/max/clamp` on `FssSize`~~ (DONE, first pass),
   `cursor`. `%` support is an **open decision** (keep as limitation vs.
   staged implementation) – see the assessment in 4.3C.
4. **Extend selectors** with pseudo-classes that map to Flutter state
   (`:hover`/`:focus`/`:disabled` via a "state" param threaded through
   `resolveStyles`, mirroring how media is threaded) — this unlocks interactive
   styling without abandoning the "no layout" stance.
5. **Golden/widget tests** for `FssBlock`/`FssSpan`/`FssList` + `var()`
   inheritance + gradients, plus committed CI (3.6).
6. **Document vs. decide** the cascade/merge semantics (close PLAN item 10)
   and the remaining "dropped" CSS-parity items, so users know the contract.
7. **Public API tightening** — stop exporting internal parser/model types (3.5).

---

*Generated from a static review of `lib/`, `test/`, `example/`, `README.md`,
`PLAN.md` and `CHANGELOG.md`.*

# Design Audit, 2026-12-09

Range: `edade37..cc3e2c3`, **fourteen commits**: v1.69.0 through v1.77.0. Previous report:
`review/2026-11-20-design-audit.md`, which audited `a1df369..edade37`. `review/declined.md` has no
rows, so no finding matches a decline.

`HEAD` is `cc3e2c3` and equals `origin/main`. The only working-tree change is this skill's own
`SKILL.md`, from a separate documentation edit that is not part of this range. This run was asked to
focus on the `samples/` fixtures.

The window is the largest since this audit began: nine new seasonal palettes with their preview
pages, calendar range rows and single-day overrides, a Passenger theme target, light Rider variants
for every season, Mermaid 12.4.0, `font-display: optional`, `h5` at 500, a visible heading permalink,
`translate="no"` on every `pre` and `code`, a status region for the copy confirmation, and four new
gates. Every payload change answers a `NOTES.md` entry (Step 2 table below).

Method: headless Microsoft Edge 158.0.4370.61 on macOS, driven over the DevTools Protocol with
`.claude/skills/design-audit/tools/probe.py`, a cold cache, and device scale 1. Responsive readings
use `Emulation.setDeviceMetricsOverride` at 320, 375, 768, 1024 and 1280 CSS pixels wide by 568, 768
and 900 high. The colour sweep screenshots at 1400 by 1200 and reads every pixel in OKLCH. `file://`
loads with jsDelivr reachable. Layout, print, focus, keyboard and performance readings are unthrottled
lab data. Field data is unavailable: no public deployment and no CrUX input for this run.

**The fixtures date themselves.** `samples/dark.html` and `samples/light.html` run the calendar
snippet, so on 2026-12-09 both render the Christmas palette. Measurements labelled "base" strip
`data-season` after load and measure the default palette. Seasonal pages such as
`samples/aurora-dark.html` carry the attribute in markup and were measured as shipped.

## Step 2: Delta

| Change | NOTES.md documents it | Obeys AGENTS.md | Obeys a settled decision | A fixture renders it |
| --- | --- | --- | --- | --- |
| `font-display: optional` on four faces | Yes, Fonts | Pass | Pass | Every fixture; CLS 0 below |
| `h5 { font-weight: 500 }` | Yes, Type scale | Pass | Pass | `samples/dark.html`, measured 500 |
| `a.headerlink` visible at rest, `a.anchor` reveals | Yes, Links | Pass | Pass | `samples/dark.html`, search `class="headerlink"` |
| Nine seasonal palette pairs | Yes, Appearance modes | Pass, no comment added | Pass | 18 preview pages, 26 gated modes |
| Calendar rows and `SEASON_OVERRIDES` | Yes, Appearance modes | Pass | Pass | Head snippet in every dark fixture |
| Passenger target, Rider and Zed light variants | Yes, Editor themes | Pass | Pass, hand-selected | `scripts/create-themes.nu --check` |
| Mermaid 12.3.0 to 12.4.0 | Yes, Mermaid | Pass, hex only | Pass | Five fences in `samples/dark.html` |
| `translate="no"` on `pre` and `code` | Yes, CONTRACT.md section 2 | Pass | Pass | Search `translate="no"` (34 in `samples/dark.html`) |
| Copy confirmation `role="status"` region | Yes, Interaction states | Pass | Pass | `.github/script-probe.py` asserts announce and clear |
| Release-table, comments-guard and instruction-files gates | Yes, AGENTS.md | Pass | n/a | CI |

Four questions per added payload line found no undocumented line, no comment in an inlined file, and
no contradiction of a recorded decision. The generator's `mark-untranslatable` pass runs on the
assembled page before the previews derive from it; every one of the 30 fixtures carries the attribute
on every `pre` and `code` tag.

### Delta findings

- **D1, new ground.** `.copy-code` has default, `:hover` and `:focus-visible` styles and no `:active`
  press state, while `.mermaid-zoom` and `.nav-list li a` both use `scale: 0.96` in `:active` (NOTES,
  Interaction states). The delta changes this control's script, so the missing state is in scope.
  Fixed in the patch.
- **D2, new ground.** `table.heatmap td.score` computes `background-position: 0% 100%` in both
  directions. The meter, the bar and the dot all flip under `dir="rtl"`; the heatmap score bar does
  not, so in RTL it grows away from the reading edge. Measured on `samples/dark.html` at 1280px.
  Fixed in the patch.
- **D3, observation, not patched.** Light-mode `--on-surface` is `oklch(0.200 0 0)`, the only neutral
  in the sheet with zero chroma. The dark palette's neutrals lean to hue 277. A tint of `0.006` at
  that hue is imperceptible and keeps every ratio. Not patched: it changes the text colour of every
  light-mode page and needs the palette gate rerun, so it is a maintainer call rather than a bug.
- **D4, tooling.** Three gates launch a browser with no profile of its own:
  `.github/render-modes.py`, `.github/script-probe.py` and `.github/season-probe.py`. With an Edge
  window open, the new process joins the running browser. `--screenshot` then exits 2, and
  `--dump-dom` never returns: the script probe sat for ten minutes before this run killed it. The
  mode gate fails, the probes hang, and `check` never prints `Contract OK`. With a private
  `--user-data-dir` the same three report `Mode renders OK (100 images)`, `Script binding OK (179
  assertions)` and `Season probe OK (677 assertions)`. Fixed in the patch for all three.
- **D6, tooling.** `markdown-links` resolves each target with `path expand` and then asks
  `path relative-to $ROOT`. On macOS `/tmp` is a symlink to `/private/tmp`, so a checkout at
  `/tmp/...` aborts with `The argument path is not a parent of the input path` while every link
  resolves. The same tree at `/private/tmp/...` passes with 76 links across 34 files. Report only:
  the skill's Step 7 names `/tmp`, so this run verified the patch at `/private/tmp` instead.
- **D5, tooling, not patched.** `probe.py`'s hatches list is `pre, .table-scroll, math, .math,
  pre.mermaid`. `table.tree` and the plain tables are their own `overflow-x: auto` scroll containers,
  so their cells are reported as `inHatch: false`. Page-level `scrollWidth` never exceeds
  `clientWidth`, so this is over-reporting, not a reflow failure. Left as a report item because the
  probe is skill tooling.

## Topic 1: Color and contrast

### The color judgment sweep

| Check | Measured on 2026-12-09 | Result |
| --- | --- | --- |
| Muted field, accent only where attention belongs | Share of pixels above OKLCH chroma 0.06: base dark 0.69 percent, light 0.59, Christmas 0.70. Ground-relative share (chroma above the rendered ground plus 0.04): dark 0.64, light 1.76, Aurora dark 0.49, Aurora light 0.39, Poland 0.41, Chartreuse 0.04 | Pass. The fixed threshold is calibrated on the base dark field (ground chroma 0.022). It degenerates on a saturated seasonal field: Aurora reads 94.6 percent and Chartreuse 97.1 because the ground itself is above 0.06. Use the ground-relative figure for those palettes. 60-30-10 is a heuristic, and the measured split is about 98 percent dominant, 1 to 2 percent secondary, and under 1 percent accent |
| Greyscale test | Tier luminance from resolved sRGB. Dark: h2 0.324, h1 0.378, `unverified` 0.450, `verified` and code 0.490, links and anchors 0.526, h3 to h6 0.530. Light: h2 0.137, h3 to h6 0.102, h1 0.145, links 0.144, code 0.147. The grayscale render drops accent pixels to 0.0000 | Pass. Hierarchy survives without hue, and every state that uses colour also carries a word (`.verdict`, `.verified`, `.unverified`), which is the same evidence as 1.4.1. Do not count it twice |
| Scale, not invented shades | 27 same-mode token pairs sit within 0.02 L, 0.01 chroma and 30 degrees hue of each other | Pass. Every pair is structural: `--surface` and `--code-bg` depth steps of 0.015 to 0.02 L, the data ramp sharing an accent family, and `--purple-bright` derived from `--purple`. The delta adds no new token name |
| Role names, not appearance names | Tokens added in the delta: none. The seasonal blocks restate 18 existing names | Pass, with the standing note that `--red`, `--green`, `--purple` and `--pink` are hue names on purpose. The role layer is `--link`, `--label`, `--muted`, `--on-surface` |
| One color for everything clickable | Links, headerlinks and nav links paint `--link`; nav and summary hover use `--purple-bright` as a hover affordance only | Pass |
| Every state designed | `.copy-code` has no `:active` | Finding D1, patched |
| Dark mode is not an inversion | Light ground `oklch(0.990 0.006 106.5)`, dark ground `oklch(0.288 0.022 277.5)`. Neither is pure black or white. Light chroma is lower than dark at every accent | Pass |
| Perceptual lightness, not one L per step | Light seasonal accents span 0.43 to 0.62 depending on hue; dark accents span 0.73 to 0.85 | Pass, the scale already varies L with hue |
| Tinted neutrals | Every neutral carries chroma except light `--on-surface` at `0 0` | Finding D3, not patched |
| Tinted shadows | No `box-shadow` or `text-shadow` uses `rgba(0,0,0)` or `#000`. Every shadow paints `--rule`, `--rule-light`, `--on-surface`, `currentColor` or `--ring` | Pass. `--ring` is a one-pixel inset highlight, not a shadow |
| Contrast in place, never a swatch pair | `.github/palette-check.py` reports `Palette OK (17 tokens, 26 modes)` | Pass by reference. This run did not re-run the gate's arithmetic |
| Charts label series, they do not color them | 11 `accTitle` or `accDescr` strings in `samples/dark.html`, 29 in `samples/dark-charts.html`. CSS charts carry caption, row label and a text value beside each band | Pass |

The split moved between audits only because the calendar moved: the November run measured the
Thanksgiving palette and this run measures Christmas. Report the movement as seasonal, not as drift.

### Searched

Queries: `WCAG 2.2 contrast ratio 1.4.3 1.4.11 APCA normative status`; `prefers-contrast Baseline
support value divergence`; `forced-colors mode author requirements forced-color-adjust`; `oklch
relative color syntax Baseline var() browser bugs`; `60-30-10 rule heuristic source`. Sources:
https://www.w3.org/TR/WCAG22/#contrast-minimum,
https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@media/prefers-contrast,
https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@media/forced-colors,
https://drafts.csswg.org/css-color-5/#relative-colors,
https://web-platform-dx.github.io/web-features-explorer/features/relative-color/,
https://vocab.design/sixty-thirty-ten-rule. Access date 2026-12-09. The two contrast ratios and the
forced-colors behaviour are unchanged from the prior run.

## Topic 2: Typography

`h5` at 500 renders as 500 in Chromium: h1 and h2 at 400, h3 at 650, h4 at 550, h5 at 500, h6 at 450
italic. Each level is distinct by weight, so the hierarchy holds in greyscale (Topic 1).

`font-display: optional` is the largest behavioural change in the window. NOTES states the measured
cost and the rejected metrics-matched fallback. This run confirms the result: CLS is 0 on
`samples/light.html` and `samples/light-charts.html` with fonts live, with fonts blocked, and with
Mermaid blocked. Current web.dev guidance favors `optional` for layout stability and reserves `swap`
for cases where the face must appear on first paint. The decision is reinforced, and the first-visit
Georgia render is a stated cost, not a defect.

Type scale, the `opsz` faces and the `em` heading steps are unchanged in the window. No finding.

### Searched

Queries: `font-display optional vs swap CLS guidance 2026`; `font metrics matched fallback
size-adjust ascent-override`. Sources: https://web.dev/articles/font-best-practices,
https://web.dev/articles/preload-optional-fonts,
https://developer.chrome.com/docs/modern-web-guidance/guides/visual-design/visually-stable-font-fallbacks.
Access date 2026-12-09. No type-scale decision changed, so no type-scale query was run.

## Topic 3: Layout and spacing

At the default text size, no page-level horizontal scroll appears in any of 75 fixture and viewport
pairs: `scrollWidth` stays at or below `clientWidth` (290 against 305 at 320px, 1250 against 1265 at
1280px). Tables, `pre` and `math` keep their own scroll containers. The 200 percent text case is
reported under 1.4.4.

RTL: the meter band, the bar cell and the dot cell compute `background-position: right center` under
`dir="rtl"`. The heatmap score bar does not (D2). `--page-width`, the wide measure and the type scale
are untouched and were not re-argued.

### Searched

No layout query was run. The window adds seasonal colour blocks and no layout primitive, and the
prior run's Baseline sources for `@container`, `:has()` and subgrid are still current (see the
Baseline table below, checked again this run).

## Topic 4: Accessibility

Automated and manual results are under the WCAG sweep below. Two technique notes from current
guidance apply to the components this delta touches:

- **Native `<dialog>` used modally needs neither `inert` nor `aria-modal`.** `showModal()` makes the
  rest of the page inert and the dialog implicitly `aria-modal="true"`. The probe opens the zoom
  dialog with a real click, confirms `open` and `modal`, closes it with a trusted Escape key, and
  sees focus return to the zoom button.
- **A `role="status"` region must exist before its text changes.** `highlight.js` appends the region
  to `<body>` at load and sets text after the copy succeeds. That matches the pattern MDN documents,
  and it is more reliable than changing a focused button's `aria-label`, which is not guaranteed to
  announce.

### Searched

Queries: `native dialog showModal keyboard trap inert aria-modal`; `role=status live region copy
confirmation pattern`; `focus-visible focus appearance 2.4.11 2.4.13 difference`; `WCAG 2.5.8 target
size exceptions wording`; `WCAG 1.4.12 text spacing override values`; `WCAG 1.4.10 reflow 320 256`.
Sources: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/dialog,
https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/,
https://developer.mozilla.org/en-US/docs/Web/Accessibility/ARIA/Guides/Live_regions,
https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html,
https://www.w3.org/WAI/WCAG22/Understanding/text-spacing.html,
https://www.w3.org/WAI/WCAG22/Understanding/reflow.html. Access date 2026-12-09. The research
corrected one premise: 2.4.11 is Focus Not Obscured, and the area and contrast rule is 2.4.13 AAA.

## Topic 5: Interaction and motion

All 11 `:hover` rules sit inside `@media (hover: hover)`, gated by `maintain.nu check`. Press
feedback is `scale: 0.96` in `:active` for `.mermaid-zoom` and `.nav-list li a`; `.copy-code` is
missing it (D1). With `prefers-reduced-motion: reduce`, computed transitions are `1e-05s` on the
document and the zoom button. `pre.mermaid:hover` keeps its instant, untransitioned ring.

### Searched

No interaction query was run. The window adds no transition, animation or hover rule, and the
`hover: hover` guard and the reduced-motion collapse are unchanged and gated.

## Topic 6: Pinned dependencies

| Package | Pinned | Latest | Provenance |
| --- | --- | --- | --- |
| `@fontsource-variable/source-serif-4` | 5.3.1 | 5.3.2 | Attestation published for the current version |
| `@fontsource-variable/jetbrains-mono` | 5.3.0 | 5.3.1 | Attestation published for the current version |
| `mermaid` | 12.4.0 | 12.4.1 | Attestation published for the current version |
| `@highlightjs/cdn-assets` | 11.12.0 | 11.12.0 | Attestation published for the pinned version |

All four pins are exact and none uses a range. `npm view <pkg> dist.attestations` reports an SLSA
provenance attestation for the current version of each package. This run did not query the attestation
for the three pinned versions that sit behind the current one, so treat the pinned tarballs as
unverified here. A patch bump is available for the two fonts and for Mermaid. Take Mermaid through
`nu scripts/maintain.nu mermaid <version>`, not through this patch. The two font URLs are edited by
hand and would need regeneration and a release; this run proposes no bump.

Every jsDelivr URL loads through a construct with no SRI hook: `@font-face src: url()` and a bare
ESM specifier cannot carry `integrity`. The supply-chain question is the npm package's provenance,
which all four answer.

### Searched

No web query was run for this topic. The checks are registry reads:
`rg -o 'npm/[a-z0-9@/.-]+@[0-9.]+'`, `npm view <pkg> version`, and `npm view <pkg>
dist.attestations`, run 2026-12-09.

## Topic 7: Performance and stability

| Fixture | CLS, live | CLS, fonts blocked | CLS, Mermaid blocked | LCP candidate time, live |
| --- | --- | --- | --- | --- |
| `samples/light.html` | 0 | 0 | 0 | 100 ms |
| `samples/light-charts.html` | 0 | 0 | 0 | 60 ms |

Current good thresholds remain LCP 2.5 s, INP 200 ms and CLS 0.1 at the 75th percentile. Field data
is unavailable for a `file://` fixture; INP is not measurable in the lab and is reported as
unavailable rather than replaced with TBT. The stylesheet is inline, so there is no render-blocking
stylesheet request. The only third-party origin is jsDelivr. Author-sheet coverage is 303 of 303
rules on `samples/light.html` and 263 of 263 on `samples/light-charts.html`, with no unused rule
reported. Coverage cannot prove a rule is unused by consumers, so no removal is proposed.

### Searched

Queries: `Core Web Vitals thresholds 2026 LCP INP CLS`; `CLS definition change 2026 webfont swap
layout shift`; `LCP font swap candidate`. Sources: https://web.dev/articles/vitals,
https://web.dev/articles/cls, https://web.dev/articles/lcp,
https://chromium.googlesource.com/chromium/src/+/main/docs/speed/metrics_changelog/2026_02_cls.md,
https://web.dev/blog/crux-experimental-soft-navs. Access date 2026-12-09. The thresholds are
unchanged and no CLS definition change is recorded for 2026.

## Standards status

Checked 2026-12-09.

| Area | Status | Source |
| --- | --- | --- |
| WCAG 2.2 | W3C Recommendation, most recent publication 2024-12-12. Errata only since (2025-06-27, 2025-10-28, 2026-08-17). 86 active criteria: 31 A, 24 AA, 31 AAA. No WCAG 2.3 exists | https://www.w3.org/TR/WCAG22/ and https://www.w3.org/standards/history/WCAG22/ |
| WCAG 3.0 | Working Draft, 2026-09-10. Not a Recommendation and not a conformance standard. Its contrast method is still undetermined | https://www.w3.org/TR/wcag-3.0/ |
| ISO/IEC 40500 | ISO/IEC 40500:2025, 2nd edition, published 2025-09-24, corresponds to WCAG 2.2. Stage 90.92, a revision is under way. No 2026 edition | https://www.iso.org/standard/91029.html |
| EN 301 549 | V4.1.1 (2026-09) published 2026-09-02 and references WCAG 2.2. It is not yet cited in the EU Official Journal. The OJ-cited version remains V3.2.1 (2021-03), which references WCAG 2.1 | https://www.etsi.org/deliver/etsi_en/301500_301599/301549/04.01.01_60/en_301549v040101p.pdf |
| Baseline | Three tiers: Limited, Newly available, Widely available. Widely available is 30 months after Newly available, subject to the Firefox ESR condition | https://web-platform-dx.github.io/baseline/ |

This report maps technical criteria only. It claims no legal compliance, and it does not treat a
published EN version as harmonised without an Official Journal citation. APCA is not a normative
requirement anywhere: WCAG 3 calls its contrast method undetermined and APCA's own documentation
calls it a candidate.

### Searched

Queries: `WCAG 2.2 current Recommendation December 2026`; `WCAG 3.0 Working Draft 2026`; `ISO/IEC
40500 2025 edition`; `EN 301 549 V4.1.1 Official Journal`; `web-platform-dx Baseline definition`.
Sources listed in the table above, plus https://www.w3.org/WAI/standards-guidelines/wcag/ and
https://eur-lex.europa.eu/eli/dec_impl/2021/1339/oj/eng. Access date 2026-12-09.

## Modern CSS Baseline review

Status on 2026-12-09. "Use" counts declarations or selectors in `tufte-dracula.css`.

| Feature | Tier | Newly available | Use | Fallback or reason not to adopt |
| --- | --- | --- | --- | --- |
| `@container` | Widely available | 2023-02-14 | 2 | Container query for `.scorecard`, documented in NOTES |
| `:has()` | Widely available | 2023-12-19 | 5 | Scopes the container to sections that hold a card |
| Subgrid | Widely available | 2023-09-15 | 0 | Not adopted; the meter uses two explicit grid tracks |
| `@layer` | Widely available | 2022-03-14 | 1 | The whole sheet sits in one layer |
| Native nesting | Widely available | 2023-12-11 | 0 | Flat rules keep the payload readable without a preprocessor |
| `@scope` | Newly available | 2026-03-24 | 0 | Nothing needs it; the sheet has one scope |
| `oklch()` | Widely available | 2023-05-09 | 459 | The palette source of truth |
| `color-mix()` | Widely available | 2023-05-09 | 7 | Used for guides and tints |
| Relative color syntax | Newly available | 2024-09-16 | 9 | Documented floor: browsers before that date keep the base fill. No `@supports` twin, by decision |
| `clamp()` | Widely available | 2020-07-28 | 3 | Root and heading sizes |
| Logical properties | Widely available | 2021-09-20 | 14 | Direction-safe sides |
| `aspect-ratio` | Widely available | 2021-09-20 | 1 | Reserved image box |
| Flexbox `gap` | Widely available | 2021-04-26 | used | Layout |
| Dynamic viewport units | Widely available | 2022-12-05 | 2 | Safe-area and small-viewport handling |
| Scroll-driven animation | Newly available | 2026-10-27 | 0 | Not adopted; no scroll-linked effect exists |
| View Transitions | Newly available | 2025-10-14 | 0 | Considered for the overlay and passed over in NOTES |
| `@starting-style` | Newly available | 2024-08-06 | 0 | The overlay has an opacity transition that covers the need |
| Grid Lanes | Limited availability | none | 0 | Not Baseline |
| `sibling-index()` | Newly available | 2026-08-18 | 0 | Not adopted |
| Anchor positioning | Limited availability as observed | none current | 0 | Blocked on Firefox at the access date; not adopted |
| `@property` | Newly available | 2024-07-09 | 0 | Not adopted |

Seven of these features changed tier during 2026, including `:has()` and subgrid reaching Widely
available and Anchor Positioning falling back to Limited. None of the changes makes a rejected
alternative viable, so there is no challenge to a settled decision. Mobile-first authoring remains
current practice; the settled layout decisions are unchanged.

## Responsive usability sweep

Five fixtures at 15 viewports each, 75 loads. `samples/dark.html`, `samples/dark-charts.html`,
`samples/dark-conn-map.html`, `samples/aurora-dark.html`, `samples/light.html`.

- **Page overflow:** none. `scrollWidth` never exceeds `clientWidth`; the largest pair is 290 against
  305 at 320px, and 1250 against 1265 at 1280px.
- **Overflow inside hatches:** every overflowing element resolves to a scroll container. Most sit
  inside `.table-scroll`; `table.tree` and the plain `table[tabindex="0"]` are their own
  `overflow-x: auto` scrollports (D5).
- **Target size:** 83 to 84 interactive targets on the full fixture, 27 on the charts fixture. 19 to
  20 sit under 24 by 24 (checkboxes at 18.3, inline links), and the 24px spacing circle test finds no
  overlap, so 2.5.8 passes. 33 to 34 sit under 44 by 44, reported separately as a usability gap per
  AGENTS.md. Nothing new in the window changed either number materially.
- **States:** the fixtures implement no loading or error state. The filter demonstrates its empty
  result, and the status region reports `0 entries`.

## Accessibility tool and keyboard checks

- Tab order follows DOM order through the TOC, filter, 34 copy buttons, five zoom buttons and the
  scroll regions.
- Every interactive element has a visible ring: `outline: 2px solid` in `--link`, 3px under
  `prefers-contrast: more`. `noVisibleFocus` is empty.
- The filter: label associated (`nav-filter`), `role="status"` result count, filtering from 4 entries
  to 0 without navigation.
- The zoom dialog opens modal, closes on a trusted Escape, and returns focus to the button.
- Forced colors: the meter track is a 1px border, the fill images disappear, and the dot keeps its
  structure. No component relies on a background image alone.
- Reduced motion: transitions collapse to `1e-05s`.
- Text spacing overrides: no overflow at 1265 client width.
- 200 percent text zoom at 1280: no overflow. At 320 plus 200 percent text the page scrolls
  sideways (460 against 305). This repeats the previous report's row and matches the accepted gap in
  NOTES, Direction, zoom and growth.

## WCAG conformance sweep

WCAG 2.2, Recommendation of 2024-12-12. 86 active criteria. Rows outside the fixed table are either
not applicable to a static template or covered by the out-of-scope note at the end.

| Criterion | Level | Status | Evidence |
| --- | --- | --- | --- |
| 1.1.1 Non-text Content | A | Pass | Headerlink SVG is `aria-hidden` and its link carries `aria-label`. Mermaid fences carry `accTitle` and `accDescr`. Decorative pseudo content has an empty alt twin |
| 1.3.1 Info and Relationships | A | Pass | Table headers use `scope`; heading order has no skips in 30 fixtures; `dl.meter` has one `dt` and two `dd` |
| 1.3.2 Meaningful Sequence | A | Pass | DOM order matches visual order; the conn-map flex reorder is documented and keeps reading order |
| 1.4.1 Use of Color | A | Pass | Every colour-coded state also carries a word or a glyph |
| 2.1.1 Keyboard | A | Pass | Zoom buttons, scroll regions and the filter are reachable and operable |
| 2.1.2 No Keyboard Trap | A | Pass | Escape closes the dialog and returns focus to its button |
| 2.4.2 Page Titled | A | Pass | Each fixture has a distinct `<title>`; seasonal previews name the season and appearance |
| 2.4.3 Focus Order | A | Pass | Tab order follows the document |
| 2.4.4 Link Purpose (In Context) | A | Pass | Headerlink names its heading; the outbound arrow is presentational and the link text carries the purpose |
| 2.5.3 Label in Name | A | Pass | Button text `Zoom diagram` is a prefix of its `aria-label` |
| 3.1.1 Language of Page | A | Pass | `lang="en"` on every fixture, including seasonal previews |
| 3.2.1 On Focus | A | Pass | Focus never changes context |
| 3.2.2 On Input | A | Pass | The filter updates a list and a status count, never navigates |
| 4.1.2 Name, Role, Value | A | Pass | The scroll regions carry `role="region"` and a label; the dialog and zoom button are native |
| 1.4.3 Contrast (Minimum) | AA | Pass | Cross-reference the palette gate, 26 modes |
| 1.4.4 Resize Text | AA | Pass at 200 percent | No overflow at 1280. The 320 plus 200 percent combination is the accepted gap stated in NOTES |
| 1.4.10 Reflow | AA | Pass | No two-dimensional page scroll at 320px outside opt-in hatches |
| 1.4.11 Non-text Contrast | AA | Pass | Focus rings and borders are gated; forced-colors borders measured |
| 1.4.12 Text Spacing | AA | Pass | Overrides measured, no overflow |
| 1.4.13 Content on Hover or Focus | AA | Pass | The only hover reveal is the anchor, which also reveals on focus and stays while focused |
| 2.4.6 Headings and Labels | AA | Pass | Headings describe their sections; the filter has a label |
| 2.4.7 Focus Visible | AA | Pass | Every target has a visible ring in every mode |
| 2.4.11 Focus Not Obscured (Minimum) | AA | Pass | The sticky copy button and sticky table headers sit inside their own scrollports and never cover a focused control |
| 3.2.3 Consistent Navigation | AA | Pass | One nav block, one order |
| 3.2.4 Consistent Identification | AA | Pass | Copy and zoom buttons are labelled consistently |
| 2.5.7 Dragging Movements | AA | Not applicable | No dragging feature exists |
| 2.5.8 Target Size (Minimum) | AA | Pass | 24px circle test finds no overlap among undersized targets |
| 3.2.6 Consistent Help | A | Not applicable | No help mechanism |
| 3.3.7 Redundant Entry | A | Not applicable | No multi-step form |
| 3.3.8 Accessible Authentication (Minimum) | AA | Not applicable | No authentication |
| 4.1.3 Status Messages | AA | Pass | The filter result count and the copy confirmation are `role="status"` |

Relevant AAA criteria, tracked separately:

| Criterion | Level | Status | Evidence |
| --- | --- | --- | --- |
| 2.4.12 Focus Not Obscured (Enhanced) | AAA | Pass | Nothing covers a focused control |
| 2.4.13 Focus Appearance | AAA | Pass | 2px (3px in high contrast) ring in `--link`, gated above 4.2:1, meets the area and 3:1 change requirement |
| 2.5.5 Target Size (Enhanced) | AAA | Gap | 33 of 83 targets are under 44 by 44. Reported as a usability gap, not as an AA failure |
| 3.3.9 Accessible Authentication (Enhanced) | AAA | Not applicable | No authentication |

Out of scope, stated once: 1.2.x (no audio or video), 2.2.x (no timers), 2.3.x (no flashing), 2.4.1
and 2.4.5 (single-document template), 2.5.1, 2.5.2 and 2.5.4 (no pointer gestures), and 3.1.2 (single
language by convention).

## Ungated-rules sweep

| Rule | Status | Evidence |
| --- | --- | --- |
| No comment in an inlined payload file | Pass | `rg -n '/\*' tufte-dracula.css` returns line 2 only. Zero hits in `mermaid.js`, `filter.js`, `highlight.js`. Now gated by `comments-guard` |
| Every `var(--x)` resolves or has a fallback | Pass | Four references resolve through a fallback: `--timeline-date`, `--icon-color`, `--bar`, `--natural-width` |
| Sides are logical, never physical | Pass with one exception | No `border-left`, `padding-left` or `margin-left`. The sidenote `float: right` fallback is documented. The background-position keyword in the heatmap is D2 |
| Every `:hover` rule sits in `@media (hover: hover)` | Pass | 11 rules, all within lines 534 to 545, and gated |
| Decorative pseudo content has an alt twin | Pass | Each string-valued `::before` and `::after` has its ` / ""` twin on the next line |
| Selectors with no fixture instance are documented or candidates | Pass | `.hm`, `table.heatmap` and `td.score` render in `samples/dark.html` |
| Mermaid colours are hex | Pass | No `oklch()` or `var()` in a colour position |
| Exact CDN pin | Pass | Six URLs, four packages, no range |
| No line-number citation into a generated file | Pass | CONTRACT pointers resolve, 54 search strings |
| New composite grounds have a NOTES entry or a gate | Pass | The 26 mode grounds are gated by `palette-check.py` |

Out of scope for this skill, and therefore not read this run: Filter, Unclaimed elements, Markdown
coverage, Raw HTML and other generators, Repo layout, and Odds and ends.

## Challenges a settled decision

None. No current source makes a rejected alternative viable. The wide measure, the type scale, the
`h1` and `h2` weight and the light-mode palette were re-read and stay as recorded.

## Patch

`review/2026-12-09-design-audit.patch` carries four changes against `HEAD`:

1. `.copy-code:active { scale: 0.96; }`, matching the sheet's press pattern (D1).
2. `[dir="rtl"] table.heatmap td.score { background-position: right bottom; }` (D2).
3. A private `--user-data-dir` in `.github/render-modes.py`, `.github/script-probe.py` and
   `.github/season-probe.py` (D4), so every browser gate runs while a browser window is open.
4. Nothing else. D3, D5 and D6 are report items.

Applying the patch, updating NOTES.md, appending to `review/declined.md`, bumping a CDN pin and
cutting a release are separate asks.

## Verification

`Verified: the patch applies to HEAD with git apply in /private/tmp/audit-verify, and
nu scripts/maintain.nu check prints Contract OK after build-sample.nu regenerated there.`

The run used the plain `/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge` binary while
an Edge window was open. Gate lines: `Palette OK (17 tokens, 26 modes)`, `Mode renders OK (100
images)`, `Script binding OK (179 assertions)`, `Season probe OK (677 assertions)`, `Generated files
fresh`, `Themes fresh`, `Contract OK.`

Both CSS fixes were re-rendered in the patched tree. `table.heatmap td.score` computes
`background-position: 100% 100%` under `dir="rtl"`; it computed `0% 100%` before. `.copy-code`
computes `scale: 0.96` while the mouse button is held; it computed `none` before. The patched
`render-modes.py` renders 100 images with the default binary, which the unpatched script could not do
while a browser window was open.

The worktree lives under `/private/tmp`, not `/tmp`, because `markdown-links` cannot resolve a root
under the `/tmp` symlink (D6).

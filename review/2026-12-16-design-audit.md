# Design Audit, 2026-12-16 (scoped: Mermaid 12.4.0 -> 13.0.0)

Scoped run, not a periodic sweep. The user asked for a design audit of the changes around the
Mermaid 13 update. The audited delta is the uncommitted working tree on `fix/mermaid-13`: the
Mermaid 13 migration plus its generated samples and documentation. Topics outside the Mermaid
delta were checked only where the changed files reach them.

Commit context: since the previous report's `cc3e2c3`, three commits landed through `1cde2db`
(`v1.77.1`, `v1.78.0`, and the ollama configuration chore). None of those three committed changes
is part of the Mermaid migration. The Mermaid delta itself is unstaged working-tree change on top
of `1cde2db`. Previous report: `review/2026-12-09-design-audit.md`, which audited
`edade37..cc3e2c3`. `review/declined.md` has no rows.

Method: Google Chrome for Testing 159.0.8154.6 headless, driven over the DevTools Protocol with
`.claude/skills/design-audit/tools/probe.py` and custom CDP probes, using the real fixtures and
the real inlined `mermaid.js` from jsDelivr. Responsive readings cover 320, 375, 768, 1024 and
1280 CSS pixels wide by 568, 768 and 900 high. Print and RTL readings use CDP emulation. Lab data
is unthrottled; field data is unavailable for a `file://` fixture.

## Step 2: Delta

The three commits since `cc3e2c3` add the card frame vocabulary, the copy-button press state and
RTL heatmap bar, and the stable browser gates. Those changes were audited in the prior `v1.78.0`
work and are not repeated here. The Mermaid delta on the working tree is:

| Change | NOTES.md documents it | Obeys AGENTS.md | Obeys a settled decision | A fixture renders it |
| --- | --- | --- | --- | --- |
| `mermaid.js` pin from `mermaid@12.4.0` to `@mermaid-js/mermaid-max@13.0.0` | Yes, Mermaid / Init config | Pass, exact pin, no comments | Pass | All 21 fixture Mermaid fences render in `samples/dark.html` and `samples/dark-charts.html`; 2 more in `dark-conn-map.html`; all 30 fixtures pass the existing mode render gate |
| `look: 'classic'` removed; `htmlLabels: true` added | Yes, Mermaid / Init config | Pass, no comments | Pass, preserves v12 label markup and classic `theme: 'base'` geometry | `.nodeLabel` present in flowchart, sequence, xychart and usecase labels |
| `tufte-dracula.css` cluster selector changed to `.cluster-label .nodeLabel` | Yes, Mermaid / Large maps and Diagram types | Pass, no comment added | Pass, replaces the v12 `p`/`span` selector with the v13 HTML labels DOM | `samples/dark-conn-map.html` and `samples/dark.html`; mutation check in the probe fails with the old selector |
| `scripts/maintain.nu` package tracking and `cdn-pins` name | Yes, Mermaid / Init config | Pass | Pass | `cdn-pins` reports 6 URLs, 4 packages |
| `.github/script-probe.py` colour parsing, role name and palette checks | Probe docstring updated | Pass | Pass after D1 and D2 below | `Script binding OK` |
| `NOTES.md`, `CONTRACT.md`, `README.md`, `AGENTS.md`, `mermaid-palette.json` comments | This delta itself | Pass after the AGENTS change; no em-dash or en-dash | Pass | Not a render target |
| Regenerated `samples/*.html` | Generated from the payload | Pass | Pass | `Generated files fresh` |

The working-tree delta adds no CSS colour declaration, no token, no layout rule and no inlined
script comment. `maintain.nu check` reports `Palette OK (17 tokens, 26 modes)`, `Mode renders OK
(100 images)`, `Season probe OK (677 assertions)` and `Contract OK`.

### Delta findings

- **D1, new ground.** The Mermaid palette runtime probe covered only 16 of 24 palettes for
  flowcharts and only 5 of 11 season palettes for charts. The four seasons added after the
  original probe (`halloween`, `aurora`, `oktoberfest`, `birthday`) were never rendered through
  `mermaid.js` by the probe, so a Mermaid palette regression in those seasons could pass every
  gate. The probe's distinctness guard also required one key to be unique across all palettes;
  Poland light and Birthday light share `nodeBorder` `#8e3565`, so simply adding the seasons made
  it exit. Extending the probe in the patch to all 24 flowchart modes and all 24 chart modes, and
  checking distinct four-colour tuples instead of per-key uniqueness, passes with 293 assertions.
- **D2, new ground.** Mermaid 13 removed the SVG `<style>` sheet that carried the old
  `darkMode` readout, and the delta removed the `dark-mode` assertion with it. `darkMode` is not
  inert: toggling it changed three diagrams in `samples/dark-charts.html` (`kanban`, `gitGraph`,
  `treemap`). The patch restores a `dark-mode` assertion by reading the kanban root style, which
  carries `l - 10` when dark and `l + 10` when light, for all 24 chart modes.
- **D3, new ground, documentation.** `mermaid-palette.json`'s top `_comment` still said
  `mermaid.js carries both` while the file carries 24 palettes across 11 seasons. The patch
  updates that sentence to name every palette; no comment key was added.
- **D4, new ground, gate.** `AGENTS.md` now states the v13 requirements `htmlLabels: true` and no
  `look`, while `maintain.nu check` and the contract workflow only gated `theme: 'base'`.
  `htmlLabels` is indirectly covered by the probe's `.nodeLabel` assertions, but `look` has no
  gate and would only print a Mermaid warning. The patch adds the two configuration checks to both
  the local contract checker and the CI workflow so they stay in step.

### Previous report claims re-checked

The 2026-12-09 report said all four pinned packages were current and that Mermaid was 12.4.0.
Rechecked on 2026-12-16: `mermaid` and `@mermaid-js/mermaid-max` both publish 13.0.0 today, and
the Mermaid delta now pins `@mermaid-js/mermaid-max@13.0.0`. The report's `darkMode` claim was
about the v12 tooltip style readout; that readout is gone in v13, which D2 records and replaces.

## Topic 1: Color and contrast

The Mermaid delta adds no colour table entry: the twelve hex maps in `mermaid.js` are unchanged,
the 24 palette sections in `mermaid-palette.json` are unchanged, and the CSS palette block is
unchanged. `palette-check.py` reports `Palette OK (17 tokens, 26 modes)` and `.github/script-probe.py`
passes palette assertions in all 24 modes after the patch.

Relevant rendered measurements:
- Cluster label `.cluster-label .nodeLabel` computes on-surface in forced light (`oklch(0.2 0 0)`),
  dark (`oklch(0.977 0.012 95)`) and print (`oklch(0.977 0.008 106.545)` on the frozen dark
  surface), and the temporary `--on-surface: #010203` probe drives it to `rgb(1, 2, 3)`, proving
  the stylesheet override beats the inline label colour.
- Mermaid 13 renders its SVG through CSS custom properties and relative colour functions. The
  stylesheet's relative-colour floor (Newly available, 2024-09-16) therefore also applies to
  Mermaid output; NOTES records this in Mermaid / Init config. No fallback is added there.

### Color judgment sweep

The full pixel accent-coverage and greyscale sweep was not rerun in this scoped run; the delta
adds no colour token or CSS colour declaration. Prior 2026-12-09 measurements stand for the
unchanged rules, and the palette gate re-ran today. Treat those prior pixel values as carried
evidence, not as a new measurement.

| Check | Result this run |
| --- | --- |
| Muted field, accent coverage | Not rerun; no colour changed |
| Greyscale test | Not rerun; no colour or state changed |
| Scale, not invented shades | Pass; delta adds no token |
| Role names, not appearance names | Pass; no token name added |
| One colour for clickable | Pass; no link or button rule changed |
| Every state designed | Pass; press, hover, focus unchanged from prior audit |
| Dark mode is not inversion | Not rerun; palette tokens unchanged |
| Perceptual lightness | Not rerun; palette tokens unchanged |
| Tinted neutrals | Not rerun; palette tokens unchanged |
| Tinted shadows | Pass by inspection; no shadow rule changed |
| Contrast in place | Pass by gate: `Palette OK (17 tokens, 26 modes)` |
| Charts label series | Pass; the 14 chart fixture fences still carry `accTitle` and `accDescr` and Mermaid 13 emits SVG `<title>`/`<desc>` for every one |

### Searched

Web search returned HTTP 402 this run. Direct fetches checked
https://www.w3.org/TR/WCAG22/ (Recommendation 12 December 2024),
https://www.w3.org/TR/wcag-3.0/ (Working Draft 10 September 2026),
https://web.dev/articles/vitals (thresholds LCP 2.5 s, INP 200 ms, CLS 0.1, updated 2024-10-31)
and https://web-platform-dx.github.io/web-features-explorer/features/relative-color/ (Newly
Available since 2024-09-16, expected Widely Available 2027-03-16). Access date 2026-12-16.

## Topic 2: Typography

No typography source changed in the Mermaid delta. The Mermaid 13 HTML labels plugin keeps the
same `fontFamily` and `fontSize` theme values, and the components probe measured the existing
type ladder unchanged (`h1` and `h2` at 400, `h3` 650, `h4` 550, `h5` 500, `h6` 450 italic; body
450). No finding.

### Searched

Web search unavailable (HTTP 402). No typography query was run for this scoped Mermaid delta.

## Topic 3: Layout and spacing

The responsive sweep ran 45 loads across `samples/dark.html`, `samples/dark-conn-map.html` and
`samples/dark-charts.html` at all 15 width and height combinations. `scrollWidth` never exceeded
`clientWidth` (`290` against `305` at 320px, `1250` against `1265` at 1280px), with no
non-hatch overflow. The Mermaid 13 diagrams stay inside `pre.mermaid` hatches; the explicit
`layout: elk` connections map renders through the lazily registered layout plugin, and the
default layered layout renders without overflow. No layout rule, breakpoint or `--page-width`
was changed. No finding.

### Searched

No layout query was run. The Mermaid delta changes no layout primitive and the 2026-12-09
Baseline sources for existing layout features are unchanged.

## Topic 4: Accessibility

The accessibility probe on `samples/dark.html` measured 82 tab stops with no missing visible
focus, the filter label associated with `nav-filter`, its `role="status"` changing from
`4 entries` to `0 entries`, the zoom dialog opening modal with label
`Zoom diagram: Decision flow sample`, closing on a trusted Escape and returning focus to
`BUTTON.mermaid-zoom`, reduced-motion transitions collapsing to `1e-05s`, and no overflow under
text-spacing overrides at 1280. At 320px with 200 percent text the page scrolls sideways (`459`
against `305`), matching the accepted gap in NOTES, Direction, zoom and growth.

Mermaid-specific accessibility check: every Mermaid 13 fixture SVG carries a `<title>` and
`<desc>` generated by Mermaid from `accTitle` and `accDescr`; `mermaid.js`'s shim remains only as
a fallback when a render leaves none. The script probe asserts every `pre.mermaid` carries a
`<title>`. No new violation found.

### Searched

Web search unavailable (HTTP 402). The prior 2026-12-09 sources for native dialog, live regions,
focus appearance, target size, text spacing and reflow remain the references. Access date
2026-12-16.

## Topic 5: Interaction and motion

No interaction or motion rule changed in the Mermaid delta. The zoom button opens the dialog,
Escape closes and restores focus (measured above), every hover rule remains inside
`@media (hover: hover)` (11 rules, gated), and reduced motion collapses transitions. No finding.

### Searched

No interaction query was run for this scoped delta.

## Topic 6: Pinned dependencies

| Package | Pinned | Latest on 2026-12-16 | Action |
| --- | --- | --- | --- |
| `@mermaid-js/mermaid-max` | 13.0.0 | 13.0.0, published 2026-12-16T20:53Z | Bumped by the user's Mermaid 13 request; exact pin; attestation published |
| `mermaid` (transitive, inside `mermaid-max` 13.0.0) | 13.0.0 | 13.0.0, published 2026-12-16T20:56Z | Satisfied by the bundle; exact dependency in `mermaid-max` |
| `@mermaid-js/layout-elk` (transitive in `mermaid-max` 13.0.0) | 13.0.0 | 13.0.0 | Satisfied by the bundle |
| `@highlightjs/cdn-assets` | 11.12.0 | 11.13.0 | Not part of the Mermaid delta; no bump proposed |
| `@fontsource-variable/source-serif-4` | 5.3.1 | 5.3.2 | Not part of the Mermaid delta; no bump proposed |
| `@fontsource-variable/jetbrains-mono` | 5.3.0 | 5.3.1 | Not part of the Mermaid delta; no bump proposed |

The four literal CDN pins in the inlined files are exact and carry `dist.attestations` on npm for
their current releases. `@mermaid-js/mermaid-max@13.0.0` reports the Mermaid 13 GitHub release
`mermaid@13.0.0` from 2026-12-16. Every jsDelivr URL in the payload still uses a construct with
no SRI hook (`@font-face src: url()` and a bare ESM import); provenance is the npm package
attestation, and the bundle's lazy chunks resolve under the same pinned package path. No
self-hosting change is proposed.

### Searched

No web query was run. Registry reads used `https://registry.npmjs.org/` for `mermaid`,
`@mermaid-js/mermaid-max`, `@mermaid-js/layout-elk`, `@highlightjs/cdn-assets` and the two font
packages, plus the GitHub API release tag `mermaid@13.0.0`, on 2026-12-16. Web search returned
HTTP 402.

## Topic 7: Performance and stability

| Fixture | CLS live | CLS fonts blocked | CLS Mermaid blocked | LCP live |
| --- | --- | --- | --- | --- |
| `samples/light.html` | 0 | 0 | 0 | 64 ms |
| `samples/light-charts.html` | 0 | 0 | 0 | 44 ms |

The current good thresholds remain LCP at or below 2.5 s, INP at or below 200 ms and CLS at or
below 0.1 at the 75th percentile (web.dev, updated 2024-10-31). Field data is unavailable for a
`file://` fixture; INP is unavailable in the lab and is not replaced with TBT.

The inline stylesheet still has no separate render-blocking request. The Mermaid 13 lazy ESM
bundle changed the network shape: `samples/light.html` now loads 55 resources and about 697 kB,
and `samples/light-charts.html` loads 83 resources and about 831 kB, all from the single
`cdn.jsdelivr.net` third-party origin. Author-sheet coverage reported 252 of 252 rules on
`light.html` and 98 of 98 on `light-charts.html`; the lower rule counts than the prior report
reflect this run's browser and layer measurement, not a CSS deletion. Coverage remains a
candidate list, not a reason to remove consumer rules. No finding.

### Searched

Web search returned HTTP 402; https://web.dev/articles/vitals was fetched directly on
2026-12-16 and confirms LCP 2.5 s, INP 200 ms and CLS 0.1 at the 75th percentile.

## Standards status

Checked 2026-12-16.

| Area | Status | Source |
| --- | --- | --- |
| WCAG Recommendation | WCAG 2.2, W3C Recommendation 12 December 2024, latest published version; 86 active criteria | https://www.w3.org/TR/WCAG22/ |
| WCAG 3.0 | Working Draft 10 September 2026; draft only, not a conformance standard | https://www.w3.org/TR/wcag-3.0/ |
| ISO/IEC 40500 | Not refetched this run (ISO returned HTTP 403); prior report recorded ISO/IEC 40500:2025, 2nd edition, published 2025-09-24 | https://www.iso.org/standard/91029.html |
| EN 301 549 | Not refetched this run (ETSI PDF unsupported by fetcher); prior report recorded V4.1.1 (2026-09) not yet cited in the Official Journal, with V3.2.1 (2021-03) still OJ-cited | https://www.etsi.org/deliver/etsi_en/301500_301599/301549/04.01.01_60/en_301549v040101p.pdf |
| Baseline | Three tiers: Limited, Newly available, Widely available; relative color syntax is Newly available since 2024-09-16, expected Widely Available 2027-03-16 | https://web-platform-dx.github.io/web-features-explorer/features/relative-color/ |

This report maps technical criteria only. It claims no legal compliance and does not treat a
published EN version as harmonised without an Official Journal citation.

### Searched

Web search returned HTTP 402. Direct fetches: the W3C WCAG 2.2 and WCAG 3.0 pages and the
web-platform-dx relative color page, listed above. Access date 2026-12-16.

## Modern CSS Baseline review

Status on 2026-12-16. Only the relative-color row was refetched directly this run; the other
rows carry the 2026-12-09 observations because web search was unavailable (HTTP 402) and no
feature in this delta changes their use or fallback.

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
| Relative color syntax | Newly available | 2024-09-16 | 9 sheet, plus Mermaid 13 SVG output | Documented floor: browsers before that date keep the base fill; Mermaid output shares it. No `@supports` twin by decision |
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

Mobile-first authoring remains current practice; no settled layout decision is reopened.

## Responsive usability sweep

45 loads: `samples/dark.html`, `samples/dark-conn-map.html` and `samples/dark-charts.html` at
320, 375, 768, 1024 and 1280 wide by 568, 768 and 900 high.

- **Page overflow:** none. `scrollWidth` never exceeds `clientWidth`; the largest pair is 290
  against 305 at 320px and 1250 against 1265 at 1280px, with no non-hatch overflow.
- **Overflow inside hatches:** Mermaid diagrams stay inside `pre.mermaid`; tables and code keep
  their documented scroll containers.
- **Target size:** the accessibility probe measured 83 targets on `samples/dark.html`: 19 under
  24 by 24 (checkboxes at 18.3 and inline links), with no overlapping spacing circles, so 2.5.8
  passes; 34 sit under 44 by 44 and are reported as a usability gap, separate from AA.
- **States:** loading and error states are absent from the template; the filter demonstrates its
  empty result and its status region. Mermaid 13 renders every fixture diagram with a title and
  zoom button; no fixture enters a Mermaid error state.

## Accessibility tool and keyboard checks

- Tab order follows DOM order through the TOC, filter, 34 copy buttons, five zoom buttons and
  the scroll regions; `noVisibleFocus` is empty.
- The filter is labelled by `nav-filter`, reports `4 entries` and `0 entries` through
  `role="status"`, and never navigates on input.
- The zoom dialog opens modal with label `Zoom diagram: Decision flow sample`, closes on a
  trusted Escape and returns focus to `BUTTON.mermaid-zoom`.
- Reduced motion collapses transitions to `1e-05s`; text spacing overrides do not overflow at
  1280; at 320px with 200 percent text the page scrolls sideways (`459` against `305`), the
  accepted gap documented in NOTES.
- The forced-colors probe on `samples/dark.html` found no meter or chart component on that
  fixture; the forced-colors script probe in `maintain.nu check` still passes its seven
  structural assertions. No new manual keyboard failure was found.

## WCAG conformance sweep

WCAG 2.2, Recommendation of 12 December 2024. 86 active criteria. Rows outside the fixed table
are either not applicable to this static template or covered by the out-of-scope note below.

| Criterion | Level | Status | Evidence |
| --- | --- | --- | --- |
| 1.1.1 Non-text Content | A | Pass | Headerlink SVG is `aria-hidden` with an `aria-label`; every Mermaid fence has `accTitle`/`accDescr` and Mermaid 13 emits native `<title>` and `<desc>`; decorative pseudo content has an empty alt twin |
| 1.3.1 Info and Relationships | A | Pass | Tables use `scope`; heading order has no skips; `dl.meter` has one `dt` and two `dd` |
| 1.3.2 Meaningful Sequence | A | Pass | DOM order matches visual order; conn-map flex order is documented and preserves reading order |
| 1.4.1 Use of Color | A | Pass | Every colour-coded state also carries a word or glyph |
| 2.1.1 Keyboard | A | Pass | Zoom buttons, scroll regions and filter are reachable and operable |
| 2.1.2 No Keyboard Trap | A | Pass | Escape closes the dialog and returns focus to its button |
| 2.4.2 Page Titled | A | Pass | Each fixture has a distinct `<title>`; seasonal previews name season and appearance |
| 2.4.3 Focus Order | A | Pass | Tab order follows the document |
| 2.4.4 Link Purpose (In Context) | A | Pass | Headerlink names its heading; outbound arrow is presentational |
| 2.5.3 Label in Name | A | Pass | Button text `Zoom diagram` is a prefix of its `aria-label` |
| 3.1.1 Language of Page | A | Pass | `lang="en"` on every fixture, including seasonal previews |
| 3.2.1 On Focus | A | Pass | Focus never changes context |
| 3.2.2 On Input | A | Pass | Filter updates a list and status count, never navigates |
| 4.1.2 Name, Role, Value | A | Pass | Scroll regions carry `role="region"` and labels; dialog and zoom button are native |
| 1.4.3 Contrast (Minimum) | AA | Pass | Palette gate covers 17 tokens, 26 modes; rendered Mermaid cluster labels use the on-surface token |
| 1.4.4 Resize Text | AA | Pass at 200 percent | No overflow at 1280; the 320 plus 200 percent combination is the accepted gap in NOTES |
| 1.4.10 Reflow | AA | Pass | No two-dimensional page scroll at 320px outside opt-in hatches |
| 1.4.11 Non-text Contrast | AA | Pass | Focus rings and borders are gated; forced-colors rules measured |
| 1.4.12 Text Spacing | AA | Pass | Overrides measured, no overflow |
| 1.4.13 Content on Hover or Focus | AA | Pass | Only hover reveal is the anchor, also revealed on focus and persistent while focused |
| 2.4.6 Headings and Labels | AA | Pass | Headings describe sections; filter has a label |
| 2.4.7 Focus Visible | AA | Pass | Every target has a visible ring in every mode |
| 2.4.11 Focus Not Obscured (Minimum) | AA | Pass | Sticky copy button and table headers sit inside their own scrollports and never cover a focused control |
| 3.2.3 Consistent Navigation | AA | Pass | One nav block, one order |
| 3.2.4 Consistent Identification | AA | Pass | Copy and zoom buttons are labelled consistently |
| 2.5.7 Dragging Movements | AA | Not applicable | No dragging feature exists |
| 2.5.8 Target Size (Minimum) | AA | Pass | 24px spacing circle test finds no overlap among undersized targets |
| 3.2.6 Consistent Help | A | Not applicable | No help mechanism |
| 3.3.7 Redundant Entry | A | Not applicable | No multi-step form |
| 3.3.8 Accessible Authentication (Minimum) | AA | Not applicable | No authentication |
| 4.1.3 Status Messages | AA | Pass | Filter result count and copy confirmation are `role="status"` |

Relevant AAA criteria, tracked separately:

| Criterion | Level | Status | Evidence |
| --- | --- | --- | --- |
| 2.4.12 Focus Not Obscured (Enhanced) | AAA | Pass | Nothing covers a focused control |
| 2.4.13 Focus Appearance | AAA | Pass | 2px (3px in high contrast) ring in `--link`, gated above 4.2:1 |
| 2.5.5 Target Size (Enhanced) | AAA | Gap | 34 of 83 targets on `samples/dark.html` are under 44 by 44; reported as a usability gap, not an AA failure |
| 3.3.9 Accessible Authentication (Enhanced) | AAA | Not applicable | No authentication |

Out of scope, stated once: 1.2.x (no audio or video), 2.2.x (no timers), 2.3.x (no flashing),
2.4.1 and 2.4.5 (single-document template), 2.5.1, 2.5.2 and 2.5.4 (no pointer gestures), and
3.1.2 (single language by convention).

## Ungated-rules sweep

| Rule | Status | Evidence |
| --- | --- | --- |
| No comment in an inlined payload file | Pass | `tufte-dracula.css` returns line 2 only; zero hits in `mermaid.js`, `filter.js`, `highlight.js` |
| Every `var(--x)` resolves or has a fallback | Pass | The Mermaid delta changes no `var()` reference; prior references remain with their documented fallbacks |
| Sides are logical, never physical | Pass | No `border-left`, `border-right`, `padding-left`, `padding-right`, `margin-left` or `margin-right` in `tufte-dracula.css` |
| Every `:hover` rule sits inside `@media (hover: hover)` | Pass | 11 `:hover` rules, all inside the hover media block and gated |
| Decorative pseudo content has an alt twin | Pass | Prior audit confirmed each string-valued `::before`/`::after`; no rule changed |
| Selectors with no fixture instance are documented or candidates | Pass | New `.cluster-label .nodeLabel` selector renders in `samples/dark.html`, `dark-conn-map.html` and `dark-charts.html` |
| Mermaid colours are hex | Pass | `rg -n 'oklch|var\\(' mermaid.js` returns nothing |
| Exact CDN pin | Pass | Six URLs, four packages, no range; `mermaid-max@13.0.0` exact |
| No line-number citation into a generated file | Pass | `maintain.nu check` resolves all search strings |
| New composite grounds have a NOTES entry or a gate | Pass | No new colour ground; palette gate covers 26 modes |
| Mermaid 13 config `htmlLabels: true` and no `look` | Pass after patch | New checks in `maintain.nu` and contract workflow (D4) |
| Mermaid palette runtime coverage | Pass after patch | All 24 flowchart modes and all 24 chart modes (D1) |
| `darkMode` reaches output | Pass after patch | Kanban style assertion across all 24 chart modes (D2) |

Out of scope for this skill, and therefore not read this run: Filter, Unclaimed elements,
Markdown coverage, Raw HTML and other generators, Repo layout, and Odds and ends.

## Challenges a settled decision

None. No source or measurement in this run makes a rejected alternative viable. The wide
measure, type scale, heading weights and palette decisions are untouched.

## Patch

`review/2026-12-16-design-audit.patch` carries four findings against the audited working tree
snapshot:

1. `.github/script-probe.py`: all 24 flowchart modes and all 24 chart modes in the palette
   probes, tuple-based distinctness guard, and the restored `dark-mode` assertion via the kanban
   root style (D1, D2).
2. `mermaid-palette.json`: update the existing top `_comment` from `carries both` to every
   palette (D3).
3. `scripts/maintain.nu` and `.github/workflows/contract-check.yml`: gate `htmlLabels: true` and
   the absence of `look:` alongside `theme: 'base'` (D4).

The patch does not touch any inlined payload file, generated sample or token file. Applying the
patch, changing the real working tree, updating NOTES, appending to `review/declined.md`, and
cutting a release are separate asks.

## Verification

`Verified: patch applies to the audited working tree snapshot (HEAD 1cde2db plus the uncommitted
Mermaid 13 delta) and Contract OK after regeneration.`

Verification used a detached worktree at `1cde2db`, applied the working-tree Mermaid delta, then
applied `review/2026-12-16-design-audit.patch`, ran `nu scripts/build-sample.nu` and
`nu scripts/maintain.nu check`. Gate lines: `Palette OK (17 tokens, 26 modes)`, `Mode renders OK
(100 images)`, `Script binding OK (293 assertions)`, `Season probe OK (677 assertions)`,
`Generated files fresh`, `Themes fresh`, `Contract OK`. The worktree was removed afterward.

Scans on the audit artifacts: no U+2014 or U+2013 in the report or patch; `rg -n '^\\+'` on the
patch for `/*`, `*/` or `//` returns no hits. Probe renders after the patch are the 293 script
assertions above, including the newly enabled seasons and the `dark-mode` check. Mutation notes:
the cluster-label assertion was previously confirmed to fail when the old selector is restored,
and the new season coverage fails on the pre-patch 16-mode probe because the old distinctness
guard refuses the shared `#8e3565` node border.

## Out of scope, by the user's scoped request

The three commits since the prior report (`v1.77.1`, `v1.78.0` and the ollama chore) are not
part of the Mermaid migration and were not re-audited in this scoped run. Topics unrelated to
the Mermaid delta were checked only where the changed files reach them. No request in this run
changes `AGENTS.md` or the design-audit skill.

## Counts

4 findings. 0 violations of a settled decision. 4 new (D1 to D4). 0 repeats. 0 challenges a
settled decision. 5 evidence checks unavailable or carried: full pixel colour sweep, ISO/IEC
40500 direct fetch, ETSI PDF direct fetch, web search (HTTP 402), and field Core Web Vitals data
(no public deployment or CrUX input).

# NOTES.md: the decisions behind the stylesheet

Every generated HTML file inlines `tufte-dracula.css`, `mermaid.js`, `filter.js` and `highlight.js`.
Those files therefore carry no comments. See `AGENTS.md`. This file holds what those comments would
say.

**This file states decisions and prohibitions. It does not carry the measurements behind them.**
Chromium measured every number. Those measurements live in git history and in the gates.
`.github/palette-check.py` and `.github/render-modes.py` enforce the color and mode claims. A number
that matters is therefore a check rather than a paragraph. When a decision here disagrees with a
gate, the gate is right.

**Do not re-litigate an entry here without a new measurement.** Several changes in this repo were
correct on paper, shipped, and then went back out. Every "do not" below is one of those.

Two comments remain in the CSS. A machine reads both.

- **Line 2, the version** (`/* Dracula-Tufte (muted) vMAJOR.MINOR.PATCH */`).
  `scripts/build-sample.nu` reads it to stamp `tokens.css`. `scripts/maintain.nu bump` rewrites it.
  Strip that line and regeneration dies. The failure is silent through a pipe, and it leaves stale
  fixtures that look correct.
- **The `/* was #rrggbb */` notes on six `:root` tokens.** Check 3 of `.github/palette-check.py`
  fails when a stated hex disagrees with its `oklch()`.

## Contents

| Section | Covers |
| --- | --- |
| [Fonts](#fonts) | Source Serif 4, the weight axis, the fallback path |
| [Type scale](#type-scale) | The one clamp, em steps, compounding traps |
| [Italics](#italics) | Which eight rules slant, and why h3 does not |
| [Width and measure](#width-and-measure) | `--page-width`, the long measure, the caps that failed |
| [Paragraphs and section rhythm](#paragraphs-and-section-rhythm) | Section gaps, `.indented`, `--space-*` |
| [Lists](#lists) | Markers, list semantics, `dl.timeline` |
| [Tables](#tables) | `table.tree`, widths, no zebra, `.num`, sticky `th`, `.table-scroll` |
| [Links](#links) | Underline floor, the outbound arrow's alt text |
| [Color and the contrast budget](#color-and-the-contrast-budget) | Grounds, floors, the data ramp, gamut, forced colors |
| [Form follows role](#form-follows-role) | Filled and outlined chips, bars and boxes, the hue budget |
| [Borrowed components](#borrowed-components) | `.kicker`, `.tag-dot`, `.live-dot`, `.icon-list`, `.step-chain`/`.step-hop`, `blockquote.pull` |
| [Card frames](#card-frames) | The corner-tick vocabulary, the notched `.hero`, and the mask fallback |
| [CSS charts](#css-charts) | `table.bar-chart`, the meter, the dot plot, the alpha under the number, why the pie went out, print and forced colors |
| [Tufte's chart rules](#tuftes-chart-rules) | sparkline, small multiples, fidelity probe, declined forms |
| [Image tiles](#image-tiles) | `.hero`, the caption below the image, the reserved box, why the radius sits on the image |
| [Progressive disclosure](#progressive-disclosure) | `nav.toc`, `details.deep`, the narrow and print column overrides |
| [Editor themes](#editor-themes) | Why the Rider slot map differs from the prose one |
| [Mermaid](#mermaid) | Init config, label measurement, sizing, zoom, diagram types |
| [Connections-map layout](#connections-map-layout) | `body.conn-map`, markup order, no breakouts |
| [Interaction states](#interaction-states) | Press, hover, focus rings |
| [Keyboard and assistive technology](#keyboard-and-assistive-technology) | Zoom button, modal overlay, `inert`, scroll regions |
| [Direction, zoom and growth](#direction-zoom-and-growth) | RTL, text-only zoom, safe-area insets |
| [Cascade layer](#cascade-layer) | `@layer tufte-dracula`, the `!important` inversion |
| [Appearance modes](#appearance-modes) | High contrast, light, `--mermaid-scheme`, the mode gates, the seasonal palettes |
| [Print](#print) | Token reassignment, page breaks, chip outlining |
| [Filter](#filter) | `filter.js` scope and its load-bearing decisions |
| [Nav link separators](#nav-link-separators) | The `nav > a + a` rule, the wrapped-line artefact, the current-page marker |
| [The index shell](#the-index-shell) | Why the shell is scoped to the index, the rail's numbers, and the filter box it cannot hold |
| [Version stamps are not version history](#version-stamps-are-not-version-history) | Why `bump` rewrites three anchored stamps and nothing more |
| [Unclaimed elements](#unclaimed-elements) | `mark`, `kbd`, `caption`, `figure`, `figcaption` |
| [Markdown coverage](#markdown-coverage) | What a converter emits, and how the sheet claims it |
| [Raw HTML and other generators](#raw-html-and-other-generators) | Intrinsic-width media, unbreakable tokens, permalinks |
| [Fixtures are coverage](#fixtures-are-coverage) | Which fixture details catch a regression, why a pointer is a search string, and the one check that runs the payload |
| [Repo layout](#repo-layout) | Why `scripts/` holds the Nushell, `.github/` keeps the Python, and `AGENTS.md` holds the rules |
| [Odds and ends](#odds-and-ends) | `hr`, scrollbars, `--ring`, the validator |

---

## Fonts

**The body face is Source Serif 4.** Variable, pinned to an exact jsDelivr version, roman and italic.

**The body face loads the `opsz` files, not the `wght` files.** The pinned package ships both. The
`opsz` pair keeps the full 200-900 weight range and adds the optical-size axis, which Chromium maps
from the rendered size with `font-optical-sizing: auto`. The `h1` and `h2` display sizes then draw
with finer strokes and tighter spacing, and body copy sets slightly narrower. Do not set
`font-optical-sizing: none` or a `font-variation-settings: "opsz"` value: the default is the point.
Do not switch back to the `wght` files to save the extra bytes. The fallback stack has no such axis,
which the fallback path below already accepts.

**No face-specific `size-adjust` on JetBrains Mono.** Code sits at `1rem` while body copy runs 16px
to 20px on the clamp, so one descriptor value matches the two x-heights at one body size only
(about 18px) and misses by roughly 10 percent at each end. Do not add it, and do not add
`font-size-adjust: from-font` to `body` or `code`: that inherited property shrank mono by about 10
percent in a render. The Source Serif files carry no `GRAD` axis, so no grade tuning applies.

**The webfont exists for the weight axis.** Every system serif ships only 400 and 700. Nothing else
renders the 450 that light-on-dark body copy wants, or the real 600 on `.newthought`, `strong` and `dt`.

**It also won on tabular, lining figures.** A table aligns with no OpenType feature support.
Literata, Newsreader, Lora and Petrona were rejected: Lora carries Georgia's old-style proportional
figures, and none of the five ship `smcp`, so `.newthought` small caps stay synthesized either way.

**The fallback path is a real downgrade, not an equivalence, and the repo accepts it.** Offline the
stack falls to Georgia (no 450, 500, 550 or 650; proportional figures; tables lose alignment; the
550 and 650 steps both map to 700, so `h3` and `h4` render alike, and 500 maps to 400, so `h5` falls
back to the body weight), then Noto Serif (Android/ChromeOS), then DejaVu Serif (Linux). Charter and
Palatino are deliberately absent: both exist only where Georgia already does.
`font-display: optional` keeps a first, cold load in that fallback rather than swapping the webfont
in after paint.

**`font-display: optional`, not `swap`, because the swap was the page's whole layout shift.** With
`swap` the body face arrived after first paint on a cold load and re-wrapped text across the page:
measured CLS 0.0127 on `samples/dark.html`, 0.1454 on `samples/dark-charts.html` and 0.2055 on
`samples/light-charts.html` against the 0.1 good threshold, and 0.0000 on all three with the font
requests blocked. `optional` gives the face a short block period and never swaps it in after paint;
the same three fixtures then measure 0.0000 with the requests live. **Do not switch back to `swap`
without re-measuring CLS**, and do not add a metrics-matched fallback face: a Georgia face with
`size-adjust: 90.65%` and matching ascent and descent overrides measured 0.5953 on
`samples/light-charts.html`, worse than `swap` alone. The cost is stated: on a first visit with a
cold cache, the page may render Georgia and `ui-monospace` for that view. Later loads use the faces.

**The code face is also a webfont, `'JetBrains Mono'` first**, loaded from
`@fontsource-variable/jetbrains-mono`, pinned like the body face, matching the Rider theme's editor
font. Offline it falls to `ui-monospace`. `mermaid.js` repeats the same order in both of its literals,
because the measurement font must stay the render font (see [Mermaid](#mermaid)).

**`blockquote.pull`'s glyph takes `var(--body-font)`, not a hardcoded Georgia**, which exists on
neither Android nor Linux.

**Both font stacks are tokens because three rules need the literal.** `.mermaid-zoom`'s
`font: inherit` would otherwise resolve to `pre.mermaid`'s code face, so it re-sets
`font-family: var(--body-font)` after the shorthand. `pre` sets its own family too, so a code block
with no inner `<code>` still matches its neighbors. `mermaid.js` writes the mono stack out twice as a
JS literal, because neither copy can read a custom property, and each is load-bearing for a
different reason. **That duplication is not drift to fix.**

**No `-webkit-font-smoothing: antialiased`.** That advice is for dark text on light. This theme is
the inverse, and grayscale-only antialiasing thins strokes.

## Type scale

The body `font-size` clamp is the **only fluid size lever**. The sheet sets five text steps and no
other text size. Headings that scale with body copy stay in `em`; the two small steps are in `rem`,
so a nested ratio cannot compound into a sixth size. Floor `1rem` (also the iOS input-zoom
threshold `.filter-box` inherits), cap `1.25rem`, every bound `rem` never `px`, so the page scales
with a raised browser default.

**Do not lower the floor past `1rem`** without a separate 16px floor on `.filter-box`.

```
1.75em     display: h1, .stat-strip .v
1.2em      section heading and lead: h2, .newthought
1em        body copy, prose li, .filter-box, h3-h6, pre code
1rem       structural and annotation: table, aside, nav, .scorecard, .nav-list li,
           .byline, .sidenote, cite, code, pre, footer
0.8125rem  small: .badge, .verdict, sup/sub, the outbound arrow, nav.toc,
           counts
```

**Two decorative glyphs sit outside the scale**: `blockquote.pull::before`'s opening quote
(`2.5em`) and `.mermaid-overlay::after`'s close mark (`1.75rem`). They are marks, not text, and
nothing inherits their size.

**`text-wrap: balance` sits on `h1`, `h2`, `h3` only.** They're short blocks where a stray last-line
word is the defect; `h4`-`h6` render at body size with no wider measure to justify it.

Nested ratios compound. Check the parent before adding a step. Three paid-for traps:

- **Headings are `em`, not `rem`.** Anchored to the root they'd diverge from body copy, which grows
  on a vw clamp, and h3 would render smaller than its own paragraphs.
- **`.verdict`/`.badge` size in `rem`, not `em`.** They nest inside a table or a heading, and an em
  step compounded under a smaller parent into a size below the five-step scale. Re-check both if the
  small step moves.
- **`pre code` is `font-size: 1em`** to halt the compounding; `code`/`pre` each carry `1rem`.

**Do not write a `pt` or `px` floor.** An earlier `max(Xem, 12pt)` scale pinned nine elements to one
size, made body copy the smallest text on a phone, and ignored the reader's own setting.

**`h1`/`h2` sit at weight 400. `h3` through `h6` share the body step, so weight is the ladder: 650,
550, 500, then 450 italic on `h6`.** 400 would render a heading lighter than the paragraph beneath it,
which is why the ladder starts at 650: at one size, a parent must never render lighter than its child.
**Nothing at text size may go lighter than body copy**: h3-h6, `summary`, `th`. **Do not collapse two
adjacent levels onto the same weight**, and do not flip the order: they then differ only by margin,
which no reader sees.

**`h5` sits at 500, not the 450 body weight.** At 450 it tied the paragraph under it, so only
`--label` and its margin marked it, and `--label` is dimmer than body text: the heading read as the
dimmest text in its own section. 500 keeps every level distinct and keeps `h5` at or above body copy.
**Do not drop `h5` back to 450 while `h6` stays at 450 italic**: the two then differ only by style.

**That rule now covers color too: `h5`/`h6` sit at `--label`, not `--muted`.** At body size, weight
is the only other axis marking them as headings; on `--muted` a heading was the dimmest thing in its
own section, the same inversion this file refuses for `dl.timeline > dd`. `--muted` is pinned at the
contrast floor; `--label` moves toward body text, so that's where a heading belongs. **h3/h4 stay at
`--label`, not `--on-surface`**: both are already larger or heavier, so size and weight do the work
color alone has to do at h5.

**`code`/`cite` sit at `1rem`**, x-height-matched against the mono stack.

**`li` carries no `font-size` of its own.** A smaller step read a bulleted list as subordinate to
body copy, and `nav > ul > li` compounded to the smallest text on the page. `.nav-list li` and `nav`
ask for `1rem` themselves instead.

## Italics

Eight rules slant: `.byline`, `h2`, `th`, `summary`, `blockquote`, `details.nav-group > summary`,
`.filter-box::placeholder`, `.filter-empty`.

**`h3` is upright and `h2` is italic, deliberately.** Adjacent levels sharing an italic would
distinguish neither, resting the hierarchy on size and color alone; upright h3 gives the pair a
second axis, and italic costs the most legibility at text size on a dark surface anyway.

**`summary` and `th` are both 450, italic near reading size.** At 400 each read lighter than the
copy around it. `th` can't drop its declaration (UA default is bold), so italic plus `--pink` carry
the distinction instead.

**The fixture's `placeholder` carries an example, not an instruction.** It read `Type to filter`
through v1.50.4, which restates the `<label>` directly above it and then disappears on the first
keystroke, so it spent a line of chrome teaching nothing. It is `Failed audit` now, one of the
entries the box actually filters, so a reader can type it verbatim and watch the list narrow.
**Do not delete the attribute instead.** Deleting is the cheaper fix and it was the first draft,
but `.filter-box::placeholder` is one of the eight italic rules above and the fixture set carries
this one `input.filter-box` (`samples/dark.html` and `samples/light.html`), so deleting the attribute
would leave that rule with nothing to render and no gate able to notice. **Do not put a multi-term example there either:** the example has to be one query, since
`filter.js` does a single substring match and an example like `auth, cache, deploy` would promise a
comma-separated syntax the script does not have.

## Width and measure

**Page width is one number**, `--page-width: min(90vw, 160rem)` in `:root`, shared by `body` and
`body.conn-map`'s article so the two layouts cannot drift. `90vw` is the proportional dial, `160rem`
(scales with root size) is the ultrawide backstop, `100% - 2 * var(--gutter)` on `body` is the floor
respecting the safe-area insets folded into `--gutter`.

**Do not add a second width convention, a breakpoint override, or a full-bleed breakout.** Three
failed attempts, recorded so nobody retries them: (1) a `70ch` cap plus `min-width: 1200px` override
to `80vw`, stranding copy in a narrow column and snapping width in one step; (2) a `100rem` cap, same
failure one size up; (3) a gutter-and-backstop with no proportional term, full-bleed with fixed
margins at every size. **"Unused space" is not the metric to minimize.**

### NON-NEGOTIABLE: the wide measure stays

**The long measure is closed, not a standing decision.** `AGENTS.md` carries the rule in full.
Content flows nearly the full window, well past the conventional 60-75 characters, and **nothing may
narrow the rendered width of running prose**: no `max-width`, `width`, `inline-size`, `columns`,
narrower `--page-width`, grid track, wrapper, or consumer opt-in.

**A measurement is not an argument here, and that's the whole point.** A fourth attempt (below)
produced good numbers and was rejected on sight anyway. Do not reopen this with fresh numbers, a
`better-*` review finding, a typography rule of thumb, or a WCAG citation. If a review flags the long
measure, record that it was flagged and move on.

This stylesheet serves dense reference pages with tables and diagrams, not book-length prose. Three
facts for anyone who reads on anyway: the cap belongs in `em`, **not `ch`** (a serif's average
advance is far under `0`'s width, so a `ch` cap runs longer than its number claims); it must be
scoped to section children, not a bare `p` (which also hits `.byline` and mermaid's `foreignObject`
paragraphs); and **smaller type makes the measure worse**, because the container is `vw`/`%` driven.

**Attempt 4 capped prose only and is the one worth knowing.** `--measure: 40em` on `p` (with
`dl.timeline > dd` matched), leaving `table`, `pre`, `pre.mermaid`, `.edge-list`, `.recent-groups` at
full width. It measured exactly as intended (about 70 characters per line flat from 1280 to 3440px,
against 103-144 before, no overflow anywhere) and **was rendered, compared side by side, and
rejected on sight regardless.** A capped column beside a wide container still reads as stranded copy.

Two things it did establish: a sidenote floats `width: 28%` *inside* its paragraph, so any future
cap on `p` needs a paired `p:has(:is(.sidenote, .marginnote))` rule at `cap / 0.72` to hold both; and
a `max-width` can only narrow, so it can't reintroduce a sideways scroll.

**Sidenotes stack below 1000px, not 600px**: the 28% float is narrower than any measure worth
reading between 600 and about 1280px.

**`hyphens: auto` is scoped to the two narrowest prose measures**, the sidenote (28%) and `.col-2`
(half a column). Not body copy, not `.nav-list li a` (a hyphen there reads as part of the slug), not
headings. Both fixtures carry `lang="en"`, which hyphenation requires.

**The 1000px and 600px breakpoints stay separate on purpose**: the 600px block is genuinely
phone-sized, and one breakpoint wrong for half its contents beats two with distinct reasons.

## Paragraphs and section rhythm

**`section` spacing matches `h2`'s top margin**, collapsing to one value; unequal values hid a
defect (a section opening with anything but `h2` got the smaller gap) rather than caused one.

**`section > :first-child { margin-top: 0 }` was tried and rejected**: it flattens the gap under the
byline, and in `body.conn-map` the sections are flex items where margins don't collapse at all, so a
rule tuned for the collapsing case misaligns the two columns.

**`.indented` (book setting) is opt-in, not the default**, because the two conventions can't mix on
one page without reading as an accident, and it's not what existing consumer output assumes. It's
two rules: `margin-block: 0` on paragraphs, `text-indent: 1.5em` on every `p + p` (hung off the
sibling combinator since nothing precedes the first paragraph).

**A sidenote marker must not use `vertical-align: super`**, which grows the line box and throws off
every paragraph with a note. `position: relative; top: -0.4em; line-height: 0` lifts the glyph with
no line-box impact instead.

**`.sidenote`/`.marginnote` reset what a surrounding `.newthought` inherits into them** (small caps,
weight 600, tracking, 1.2em size), so a note pins the annotation register regardless of where its
anchor lands. **Do not replace the reset with a markup rule.** A rendering invariant is the
stylesheet's job.

**`--space-*` covers block rhythm only; component padding stays literal**, tuned by measurement
rather than snapped to a scale that would move rendered boxes to satisfy an abstraction. The list
indent stays literal too, pairing with `--tree-step` rather than the vertical scale.

**`text-wrap: pretty` sits on `p`, `.sidenote`/`.marginnote`, `figcaption`/`caption`** to avoid a
stranded last-line word, for blocks too long for `balance`. Firefox falls back to normal wrapping
with no breakage.

## Lists

**A prose `ul` keeps its markers.** A global `list-style: none` reset made bulleted lists read as a
run of short paragraphs and made `li::marker` dead code. `ul`/`ol` share one indent; `ul` keeps the
muted UA marker progression.

**That's also half of a list-semantics problem: WebKit drops list semantics from `list-style: none`.**
`.nav-list`/`.icon-list` reset it on the `<ul>` itself, so both need `role="list"` in markup, a
`CONTRACT.md` consumer obligation.

### `.edge-list`

**Two tracks carry a hairline between them.** An antecedent/descendant pair reads as one unbroken
field when a gap alone separates the columns, so the second track takes
`border-inline-start: var(--edge-rule)` and the gutter becomes two half-gutters of padding instead
of a column gap. It is the same move `dl.timeline > dd` already makes: a structural hairline at
`--rule-light`, not a box and not an accent bar.

**A list with one column collapses to one track**: `.edge-list:has(> div:only-child)` sets
`grid-template-columns: 1fr`. Two empty tracks are harmless only when the second one is occupied.
A section whose only list sits in the left track wraps at half the measure and leaves a bare
half-width column beside it, which reads as missing content rather than as a layout. `:has()` is the
only selector that can ask how many children a grid received, and `:only-child` asks it at layout
time, so no count has to be passed in.

**`--edge-gutter` and `--edge-rule` exist so each collapse site resets the divider in one
declaration rather than three.** `.edge-list` collapses to one track at 600px, and again inside
`body.conn-map`, where the first section is a narrow link rail rather than a pair. A divider left
standing in either state is a stray vertical line beside nothing, so both sites set
`--edge-gutter: 0` and `--edge-rule: none`. **Do not delete either reset because the conn-map one
looks unused**: no fixture page puts an `.edge-list` in the rail, and `CONTRACT.md` § 2 leaves that
markup to the consumer, so the rule collapsing it there is defensive by design.

**`.recent-groups` does not take the same divider.** Its `auto-fit` tracks number anywhere from one
to several, and no selector knows how many tracks were laid out, so a rule cannot be placed between
them. Getting one there costs a script or a fixed column count, and both are worse than the gap.

### `.recent-groups`

**A landing index of several category lists is `auto-fit`, not a fixed column count.**
`repeat(auto-fit, minmax(min(30rem, 100%), 1fr))` sizes to whatever count a generator emits, unlike
`.edge-list`'s two fixed tracks (an antecedent/descendant pair). This is also why it needs no
breakpoint override where `.edge-list` does: below two 30rem tracks, `auto-fit` collapses to one
column on its own.

**The floor is 30rem, and the width it buys is why.** At 36rem a 1280px window held one 1152px
column, which stranded a row's date about 1100px from its title. At 30rem the same window holds two
568px columns. The floor changes nothing below roughly 1084px, where `auto-fit` collapses to one
column at either value, and nothing above roughly 1298px, where both already give two. Running prose
is untouched: `.recent-groups` still spans the full content width, and only its track count moves.
Measured 2026-10-10.

**A bare `minmax(30rem, 1fr)` only fixed the column count, not the surviving column's own width**:
it still floored at 480px, overflowing the document below that, a real WCAG 1.4.10 failure.
`minmax(min(30rem, 100%), 1fr)` is the standard guard against exactly this `auto-fit` trap.

Item count and the "View all" link are a generator concern, not a stylesheet one. An uncategorized
`.recent-group` is styled identically to a named one, one class not two.

**A `.recent-group .nav-list li` is one line while the card is wide, title leading with `.count`
trailing on the same row, never below it.** `a { display: block }` made the date wrap to its own
line beneath the title, outranking it visually. Now `display: flex`: the anchor (`flex: 1 1 auto`,
`min-width: 0`) keeps the title from wrapping and pushing the date off the row; `.count`
(`flex: none`, `--muted`, `0.82em`) never shrinks to make room. **Do not revert to
`display: block`.**

**Below a 40rem card the title wraps, and the row keeps its shape.** A 568px track truncated 42 of
120 titles in a real index, and 57 at 480px, with the generator's `title` attribute as the only
reveal. That attribute is pointer-only, so a keyboard or touch reader had no route to the full
string. `.recent-group` is now a `container-type: inline-size` context, and `@container (max-width:
40rem)` releases `white-space: nowrap`, `overflow: hidden` and the ellipsis. The condition is the
card's own width, not the window's: a 480px track inside a 1400px window wraps, a 1152px track does
not. `align-items: baseline` keeps `.count` on the title's first line, so the wrap does not repeat
the `display: block` failure above. Container size queries reached Baseline Widely available in
February 2023. Measured 2026-10-10: 0 of 120 titles clipped from 305px to 1400px, at a cost of about
200px of card height in two-column mode.

**`.recent-group` and its `.nav-list` stretch to fill the grid row** (`flex-direction: column` plus
`.nav-list { flex: 1 }`), so a card with fewer items doesn't leave its "View all" link at a different
baseline than its neighbors.

### `dl.timeline`

**A timeline entry is content, not annotation.** `dl.timeline > dd`/`dt` both take `--on-surface`
(not the plain-`dd` caption tier), since the date is the axis a reader scans. An `h3` date line is
the wrong shape too: label-tier weight 500 reads fainter than the event title, and dates never align
into a column.

**`--timeline-date` exists because era groups are separate lists**, and `max-content` sizes each
track against only its own rows, so a multi-list timeline needs `var(--timeline-date, max-content)`
to pin one width in `ch` across lists CSS otherwise cannot see (no shared-parent `subgrid` applies).

**Measure the widest label at weight 500 (what `dt` renders at) and round up.** `tabular-nums` pins
digits to `1ch`; a spelled-out century often beats a numeric range. **A short `--timeline-date` has
no CSS backstop**: `minmax(var(--timeline-date), max-content)` does not fix a bled label, since the
`1fr` sibling consumes free space first. The `CONTRACT.md` measurement instruction is the only
defense.

**`text-align: end` plus `tabular-nums` does not align mixed date formats** (real labels end in `CE`
or `s`, not always a digit); `tabular-nums` stays only to make the `ch` measurement predictable.
**`text-align: start` was rejected**, opening a wide gap between a short date and its rule.

**No `.approx` class exists for a `c.` prefix**: no generator emits a span for it, and a class with
no emitter is a guess about markup this repo doesn't control.

**A floated `.sidenote` can't escape a `dl.timeline` entry** (the float resolves against the `dd`).
**Cite a timeline entry with a `sup` link into a numbered source list instead**: better at density
too, since a margin column loses sync with its anchors down a long page.

**`white-space: nowrap` on the date releases below 760px**, where the collapsed layout has no track
left to protect and nowrap would be the one thing pushing the page wider than the viewport.

**Entry separation comes from a `dd + dt` margin, not from the grid row gap.** One row gap served
both the date-to-body rhythm and the entry-to-entry break, so a long timeline read as a single run
of text. `dl.timeline > dd + dt` takes `--space-4` in the two-column layout and `0` below 760px,
where the `dd` already carries `margin-block-end`. **Do not move entry spacing back into
`row-gap`**: it re-couples the two rhythms, and the collapsed layout then over-separates entries.

**A deep link's arrival cue is an `outline`, not the `--highlight` wash** (which takes link text
under 4.5:1). It costs no layout shift, reads distinct from the link-blue focus ring by hue, and
survives `prefers-reduced-motion` where a flash wouldn't. `dt:target` takes the orange text color
instead (an outline can't reach a `dt`, and a background wash can't either since a grid gap takes no
background). `:target` also carries `scroll-margin-block-start`, so a deep link doesn't land with its
era heading scrolled off above. **Smooth scrolling was rejected**: on a long page it becomes a long
animated scroll, and the outline already answers "where did I land".

**`.footnote-ref` is `nowrap`**, scoped there rather than to `sup` since a converter may put anything
in a bare `sup`. **The citation marker's hit area grows with `padding-block` alone**, never
`padding-inline`, which would drag the underline out past the digit.

Print: `break-inside: avoid` on the entry, never the list (a whole timeline forced onto one page is
worse). `break-after: avoid` on `dt` is not needed (the grid row travels as a unit, measured).

**The collapse to one column happens at 760px, not 600px**: the date track doesn't shrink out of the
way below that, leaving a narrow prose ribbon beside a wide empty date column, the same failure
recorded for the measure cap. **A container query was rejected**: `container-type: inline-size` on
`<article>` would apply layout containment to every consumer's whole document for one component's
breakpoint.

**`strong` carries weight 600 and no hue.** It was `--orange` until v1.57.0, which made a bold word read as a caution beside `.unverified` and `.verdict-partial`, and repainted a link it sat inside. **Do not give `strong` a color**: emphasis by weight is the Tufte form, and orange is left to the aside bar, the highlight and the status roles.

**Nothing in `dl.timeline` encodes elapsed time, by design.** A proportional axis buries most content
in a pile and most of the page in whitespace; era grouping already does the coarse chunking, and
anyone wanting a real axis wants a chart, which this stylesheet does not grow into.

**A multi-era timeline routes itself.** It splits into one `<section>` per era, each opened by an
`id`-carrying `<h2>`, and carries a page-level `<nav>` of `<a href="#id">` anchors to every group
and to `Sources` (CONTRACT.md § 2). An ungrouped list of twenty entries is a wall: a reader cannot
reach the century they want and a screen reader hears one unbroken definition list. **`nav.toc` was
rejected for this role**: it indexes a whole document by its headings and folds to two columns,
while an era router is a single row of short links with no second column to justify. **A single-era
timeline gets neither**, and no empty wrapper stands in for them.

**`Sources` is a numbered `<ol>` with an `id` per item, and every one is cited.** The `sup` links a
reader clicks are promises the list has to keep: an id the list does not carry is a dead link, and a
source no entry cites is a row with nothing to connect to. **A `<ul>` or a bare run of links was
rejected**: the `sup` markers are numbers, and only an `<ol>` makes the number on screen the number
in the list.

**A date reaches the reader as human text inside a `<time>`, with the machine value in `datetime`.**
A bare year is `<time datetime="YYYY">`, a full ISO date when the source gives one, and a full
timestamp with hours, minutes and seconds when it does; a `c.`-qualified or ranged label stays plain
text, since `<time>` takes one machine instant. **Printing the machine value at the reader was
rejected**: a raw ISO instant such as `2026-10-09T23:01:18Z` is what `datetime` is for, and a
consumer rendering it put a machine value on the surface the human date belongs on.

## Tables

**No `font-family` on `table`.** Tables inherit the body serif (tabular, lining digits by
construction). **Do not put tables in the mono stack**: costs about a quarter of table width and
puts tables in a different register from the prose.

**`table.tree` is a table, deliberately not a `treegrid`.** That role promises roving `tabindex`,
arrow keys, `aria-level`/`expanded`/`posinset`/`setsize`, a keyboard contract this repo ships no
script for, and it would strip the native row/column semantics a plain `<table>` announces. Depth is
an author attribute (`data-depth`); everything else is presentation.

- **The indent is one `--tree-step` custom property, levels 0-3 only.** `attr()` can't feed a length
  into `calc()` with useful support; a per-row custom property pushes styling into the generator. A
  level-4 row degrades to flat, not wrong.
- **Depth de-emphasizes with `--label` at levels 2-3, not smaller type** (nested ratios compound, and
  the table already sits at `1rem`).
- **The `↳` needs the same alt-text treatment as the outbound arrow** (`content: "\21B3\A0" / ""`
  behind `@supports`), or the glyph lands in the row's accessible name. **Any future decorative
  `::before` owes this.**

**`width: fit-content; max-width: 100%`, not `width: 100%`**, or a narrow table stretches to the full
page. `max-width` alone is not enough either: it cannot narrow a table below its min-content width.

**Every `table` is its own sideways-scroll container, at every width**: `display: block` with
`width: fit-content` and `overflow-x: auto` sits on the base rule, unscoped. Scoping it to a viewport
width was the earlier shape, `@media (max-width: 1000px)`, and it was wrong in the one direction
that matters: a table's min-content width does not depend on the viewport, so `max-width: 100%`
cannot hold a table floored at it. Above 1000px the page itself scrolled sideways, which is a WCAG
1.4.10 failure with no cue to the reader. Block alone would reinstate document-level scroll via
`width: auto`; `fit-content` resolves correctly for both a narrow and a wide table, so the narrow
case still hugs its content instead of stretching to the measure.

**A `table.bar-chart` is the one table that leaves the scroll container.** `fit-content` sizes it
to its two columns, and the bar column was pinned at `12rem`, so an index page carried a 300px
chart on a 1200px measure and the bars read as a legend rather than a chart. It takes
`display: table`, `inline-size: 100%`, and `table-layout: fixed` with a 30% label column, and a long
label wraps instead of widening the table. The scroll-container argument does not reach it: a
two-column chart's min-content width is a label and a number, so it has no min-content floor to
overflow. Every other table keeps the base rule.

**The scroll container's cost is the sticky header**, inert wherever it engages, deliberately: a
page that scrolls sideways is a WCAG 1.4.10 failure at every width it happens, and that outranks a
pinned header. The opt-in answer to both is `.table-scroll`. **Chromium does not strip table
semantics on `display: block`**, measured rather than assumed; role counts are identical.

**A table shows its edge shadow only where content is hidden.** The four background layers split by
attachment: two `--surface` covers scroll with the content (`local`), and two `--rule` shadows stay
fixed to the box (`scroll`). At the left edge the cover hides its shadow, so the reader sees a shadow
only on the side they can scroll toward, and both clear once the table fits. The layers sit on the
base `table` rule, which is the scroll container for every table, and on `.table-scroll`. Print turns
them off with the rest of the container.

**A sticky `th` needs an opaque background** (an inset shadow, not `border-bottom`, since
`border-collapse: collapse` would scroll the border away from the stuck header).

**No zebra striping**: it separated rows a reader could already separate by padding, and put the
code surface behind arbitrary prose cells. Two consequences: `table.tree [data-depth="0"] td` is the
only in-table fill (meaning *root row*, nothing else), and `tbody tr:hover td` keeps its `tbody`
qualifier to stay clear of `thead`.

**`.num` is an opt-in class, not a heuristic**: CSS can't tell a number from a label, and `:has()`
can't match text content. Goes on the `th` too, or the header floats off its own column.

**An unwrapped table takes `tabindex="0"` and a `<caption>`, never `role="region"`.** Every table is
a scroll container by the base rule, and an unreachable one is a 2.1.1 failure Chrome papers over (with
a non-conforming ring) but Firefox and Safari do not. `role="region"` on the `<table>` overrides
`role="table"` and takes row/column semantics with it, the same defect as `role="button"` on
`pre.mermaid`. **This rule is gated in `scripts/maintain.nu check`** (prose alone didn't hold it):
the check deletes the `.table-scroll`-wrapped case first, then asserts `tabindex="0"` on every
remaining `<table>` and no `role="region"` on any.

**`.table-scroll` is the opt-in wrapper for a wide table**: `overflow: auto` with a `70vh` cap plus
`.table-scroll > table { display: table }`, scrolling both axes and keeping the header pinned. A
wrapper scrolling only one axis does **not** work (forces the other off `visible`, so the wrapper
becomes the scrollport and the header still leaves). `tabindex="0"`, `role="region"` and a label go
on the wrapper. The wrapper stays opt-in and `overflow-x` stays on `table` too, so both paths run at
once rather than breaking un-wrapped consumers.

**`.table-scroll` carries `scroll-padding-top: 3em`, matched to the sticky `th`'s height**, or a
focused cell in an early row lands under the pinned header (WCAG 2.4.11), confirmed by a headless
repro: without it a focused link's rect sat inside the header's bounds, with it the native scroll
cleared the header by about 46px. The fixture's wide table carries one link for exactly this reason.

## Links

**Underline thickness has a 1px floor.** A sub-pixel underline paints as a faint partial-coverage
line, and the underline is the only thing that marks a link. `overflow-wrap: break-word` lets a long
URL or slug break rather than escape its container (the conn-map Links column runs as narrow as
220px).

**The outbound arrow is decorative and once reached the accessibility tree** (a screen reader read
"north east arrow" after every external label). `content: "…" / ""` gives the pseudo-element empty
alternative text, behind `@supports (content: "x" / "y")` since the alt-text syntax is a single
value a browser that can't parse it discards **whole** (Firefox ESR still ships in that state).
**The twin sits after its base rule, never above it.** `@supports` adds no specificity, so a twin
above the base loses on source order and the glyph reaches the accessibility tree anyway (a tree
cell once read "↳ F1").
`.github/script-probe.py` asserts every twin.
`\A0` keeps the arrow from an orphan line. Print drops both arrow and underline (the destination is
unreachable on paper).

**Heading permalinks (`a.headerlink`, `a.anchor`) stay glyph-sized, about 10 by 20px.** WCAG 2.5.8
passes through its spacing exception: the nearest other target sits 38px or more from each glyph's
centre at 1280px and 320px, so no 24px circle touches another. Do not pad them toward 44px: the
padding would push the heading's last line wider, and the headerlink is already visible at rest
while the anchor reveals on hover or focus.

**The copy button and the Mermaid zoom button meet the 44 by 44 usability target; the heading
permalinks deliberately do not.** The copy button is `2.75rem` square and the zoom button carries
`min-height: 44px`. `script-probe.py` asserts both from the rendered rectangle, mutated to confirm
each fails at the old size. The permalinks stay glyph-sized on the spacing exception above, because
padding them would widen the heading's last line. The headerlink stays visible at rest; the anchor
reveals on hover or focus.

**The copy confirmation is a status message, not only a label change.** `highlight.js` appends one
visually hidden `role="status"` span to `<body>` and sets its text to `Copied` after a successful
copy, clearing it when the button returns to its resting label. The button's own `aria-label`
changes too, but a focused control's name change is not something every screen reader announces; the
region is the part that carries the message. `script-probe.py` asserts the region exists, is hidden,
announces, and clears. **Do not move the message onto an `aria-live` attribute on the button**: the
shared region makes the announcement independent of which block was copied. **Do not give the region
a class**: it is created inline by the payload and hidden with `clip-path: inset(50%)`, so it adds no
selector a consumer has to ship.

`cite` is monospace and `font-style: normal`: the browser default (italic serif) is indistinguishable
from `<em>` in this theme.

## Color and the contrast budget

**The `:root` block is the only source of color truth.** `tokens.css`, `mermaid-palette.json`, and
the inline hex in `mermaid.js` are machine-checked projections of it. **Measure a composited color
from rendered pixels, never a computed value**: a computed-value reading reports the un-composited
mix, which is wrong (two surfaces went unmeasured this way for a long time).

**Text can land on three grounds** (`--surface`, `--code-bg`, `--surface-alt`) **and a new token must
clear its floor against all three.** `--surface-alt` (row-hover fill) is the harder one to check in
light mode.

**An accent can also be the ground.** `.verdict-*`, `.step-node`, `::selection` all invert and paint
`--surface` text on an accent fill; check 9 gates all three (print is exempt for `.verdict-*` alone,
since its print block swaps to an outline). **Two tokens in relative color syntax** (`--purple-bright`,
`--highlight`) **sat outside every check** until check 10 resolved and gated both; this mattered most
for `--purple-bright`, the one token putting purple text on `--code-bg` (accepted at 4.21:1, the
`.hljs-type` pair).

**Relative color syntax has no fallback, and the floor is stated here.** `oklch(from var(--x) l c h / a)`
is Newly available (web-platform-dx, since 2024-09-16), and the sheet uses it for nine declarations. The
template supports browsers from that date on. A browser without it drops the declaration and keeps the
base fill. Do not add an `@supports` twin with a hardcoded fallback color: the twin would sit outside
checks 9 and 10, which resolve the relative form, and it would drift from the token it copies.

**`prefers-contrast: more` states `--purple-bright` explicitly, as `oklch(0.885 0.060 300.909)`**,
because the base relative-color rule (`calc(l + 0.07)` off `--purple`) would land past the sRGB
ceiling once high contrast already raised `--purple`. **Do not replace it with the relative form
again**, and do not park it on the gamut boundary.

**Floors by mode: default 4.2:1, `prefers-contrast: more` 7:1, light 4.5:1, print 4.5:1.** Rule
tokens sit at 3:1 against `--surface`; the data ramp at 3.2:1.

### Tier decisions

**`--label` moves toward body text; `--muted` is pinned at the contrast floor.** They differ in
hue/chroma so the two tiers read apart where they co-occur (`.scorecard`, `.byline` above `h3`). `--muted`
cannot get quieter, so `--label` is the one that moves.

**The row-hover fill, `--surface-alt`, is a flat token that darkens, not a lightening `color-mix`.**
A `color-mix` composited to a lighter row that took every accent below 4.5:1. **Do not reach for
another `color-mix`**: `--surface-alt` already exists and needs no compositing to reason about.

**`aside` has no fill at all**, screen or paper: a tint took a `cite`/`.sc-note`/`.count`/`::marker`/
status span below floor. The orange accent bar marks the callout instead.

**`--purple` on `--code-bg` sits under the text floor, and the repo left it alone**: purple is `h2`,
the `pre` bar, `::selection`, and nothing puts purple *text* there (an `h2` never renders inside a
`pre` or cell). Recorded rather than fixed, since the token mirrors into `mermaid-palette.json` twice.

**Borders on `--code-bg` take `--rule`, not `--rule-light`** (the lighter weight fails 1.4.11 there:
`.filter-box`, `.mermaid-zoom`, `pre.mermaid:hover`). The side effect is wanted: a control now reads
stronger than a passive container like `details`.

**`em` carries no color, it inherits**: correct inside `aside`/`blockquote`/`.sidenote`, matching
surroundings rather than overriding a color they already chose.

**`--highlight` is a body-copy surface only.** `mark` pins `color: var(--on-surface)` since every
other tier fails on the wash. **Do not paint the wash under anything but body copy** (a `li:target`
highlight was built, measured, and removed on this basis).

### The data ramp

**`--data-1` to `--data-4` exist so a diagram category can't borrow a prose accent.** `--data-1`
moved off the link hue, a near-exact collision; hue separation between members is what matters, since
they co-occur in one diagram. The ramp carries its own light and print values (a single base `:root`
declaration once drew dark-ground fills on a light page). Each member holds a stated fraction of
maximum in-gamut chroma at its lightness and hue; check 8 pins those fractions.

**`--data-2` sits close to `--pink`, `--data-3` close to `--green`, left alone**: nothing in a
diagram puts a category fill beside body copy, and a move means two more hex projections to
recompute.

**`classdef`/`classdefLight` fills both exist**, check 2 gating both sets plus the
letter each paints on its own fill (`--surface` on the pale dark ramp, `--on-surface` on the
mid-tone light ramp: reusing `--surface` in light would land at 3.45-3.53:1, out of bounds).
**`CONTRACT.md` § 2 bans a `classDef name fill:#hex` line on any page that follows the reader's
appearance**, permitting it only on a page locked to one palette: a fence has no CSS to read, so one
literal hex can't follow appearance and no palette work changes that.

### Gamut and vividness

**A declared chroma sRGB can't hold is silently clipped, and every contrast check stays green**
(three high-contrast tokens shipped that way for two releases, since `oklch_to_linear` clips before
measuring). Check 7 bisects the sRGB boundary and gates every parsed token in every mode. **The trap
is directional**: the chroma ceiling shrinks as lightness climbs, so raising `L` for "more contrast"
washes a color out faster than the numbers predict. **Do not park a token exactly on the gamut
boundary**: it tips out on any later lightness nudge; each token holds a stated fraction of ceiling
instead.

**High contrast compresses the accent set (the ceiling collapses at high lightness), and no token
edit fixes that.** Text mitigates it (`verified`/`unverified`/`correction` spelled out), not color.
**Do not try to widen these by a hue move**: chroma compressed, not hue separation.

**`--red` is the loudest accent in every mode on purpose**, check 8 pins it there: its chroma is what
separates `.correction` from `h1` pink and `.unverified` orange. **`--link` and four other accents
(`--orange`, `--purple`, `--pink`, `--green`) deliberately let their fraction float** rather than
holding one pinned fraction like `--red` and the data ramp: a pin means new chromas across three
mode blocks each, re-measuring every ratio and both Mermaid projections, worth it for a status color
but not for "`h2` calmer on paper". **A table of five that's true beats a table of ten that's
aspirational.**

**Light mode holds `--orange`, `--purple`, `--pink`, `--green` and `--link` to 55 to 65 percent of their ceiling (v1.57.0).** Measured against the same ruler check 8 uses, light mode spread them from 45 percent (`--purple`) to 81 percent (`--orange`), so a status green or an orange warning outshouted an `h2` purple. Dark mode spreads 45 to 61 percent and stays unpinned, and high contrast and print are compressed by design. The light chromas moved to `--orange` 0.085, `--purple` 0.178, `--green` 0.105 and `--link` 0.056 at unchanged lightness, which holds every contrast floor (check 5 passes). **Do not widen the band, and do not pin dark mode to match**: dark is already even, and a pin there means re-measuring every dark pair for no visible change. The band is a check, mutated to confirm it fails when `--orange` returns to 0.115.

### P3 gamut for six vivid accents

**`--red`, `--orange`, `--purple`, `--pink`, `--green` and the `--data-*` ramp hold a wider,
Display-P3-reaching chroma in dark and light mode only**: high contrast and print keep original
sRGB values (high contrast is already gamut-compressed by design; a screen's P3 gamut has no
correspondence to reproducible ink). `palette-check.py`'s `P3_WIDENED`/`P3_MODES` scope the relaxed
ceiling to exactly these tokens in exactly these two modes; everywhere else the sRGB gate is
unchanged.

**`--red` and the data ramp keep their exact existing fraction**, now measured against the wider
ceiling: no re-litigation of loudness, only a wider ruler. **`--orange`/`--purple`/`--pink`/`--green`
get no pinned fraction**: their fraction of the sRGB ceiling swung wildly between modes purely by
accident of where one hardcoded chroma landed, so porting one as a "target" would state a precision
that was never designed. The rule instead: **+25% chroma, independently in dark and light**, capped
wherever it would break an existing check-5 floor (only `--purple` dark against `--code-bg` needed
the cap, to +9.3% instead of +25%, holding 4.21:1).

**High contrast now restates the data ramp explicitly** (it never had to before check 8 caught an
unstated inherited P3 chroma drifting its vividness fraction out of band), the same treatment the
other five accents already get.

**Every hex-only consumer is still sRGB and now needs gamut mapping, not a straight conversion.**
Mermaid and the editor themes all take a literal hex, except iTerm2's plist, which takes float
triples. Before this, no token's chroma ever exceeded the sRGB ceiling,
so `oklch_to_hex`'s per-channel clip was dead code. `oklch_to_hex` now reduces chroma to the sRGB
ceiling before converting (holding `L` and hue), matching what a browser's own CSS Color 4 gamut
mapping does. `mermaid-palette.json` and `mermaid.js`'s `primaryBorderColor`/`nodeBorder`
literals were recomputed to match; every other Mermaid hex was already in-gamut.

**Percent of maximum chroma is the wrong yardstick across lightness: it works only across hue.**
**Do not carry the fraction rule to the near-neutral grays** (`--label` etc).

**An APCA reading inverts the WCAG 2 story (dark mode runs below light mode on identical roles), and
no token moved because of it**: that's the known WCAG 2 overstatement of light-on-dark, not a
defect here, and a flat Lc threshold misapplies APCA, whose threshold falls with size and weight.

### What is gated, and what is open

`.github/palette-check.py` runs fourteen checks: (1) hex projections for every Mermaid palette; (2) the
`classdef` fills in both sets plus their painted letter; (3) `/* was */` provenance comments; (4)
stray hex in `mermaid.js`; (5) the contrast floor in every mode against three grounds, plus rules
and the data ramp; (6) `--mermaid-scheme` both directions, no `prefers-color-scheme` in `mermaid.js`,
and the `(max-width: 600px)` breakpoint pinned in both files; (7) sRGB gamut for every parsed token
in every mode; (8) the vividness bands; (9) the inverted accent-as-ground pairs; (10) the two
relative-color tokens per mode, plus `mark`'s alpha composite; (11) retired with the pie; (12) `--on-surface` over the
`table.bar-chart` band at its alpha, against both grounds in every mode, plus print and forced-colors
pins; (13) `.claude/statusline.sh`'s ten truecolor constants against their `:root` projections; (14)
the composite `nav.toc` ground, re-derived from the rule in every mode.

**The statusline is a derived-hex consumer no generator owns**, so it is the one place a palette
edit can leave a stale value nothing would review: a harness file, not payload, and its own comment
asks the reader to recompute by hand. Check 13 reads each constant's escape and the `#hex` beside
it, and fails on either drifting. **A statusline constant is therefore edited with its comment or
not at all.**

**Check 9 also gates its own reason for existing**: `.step-node`'s role list deliberately omits
`--data-*`, and the check says so out loud rather than leaving an untested prohibition. **A new token
joins check 5's roles, then decide whether it also belongs in check 8's table**: a light-palette
token move needs a matching Mermaid-side move, and the gate is what says so.

**Two `CONTRACT.md` § 2 requirements reach the sheet where no palette check can see them.**
`--icon-color` on `.step-node` (inline `style` attribute) is gated in `scripts/maintain.nu check`
instead, scanning every fixture for a banned `--data-*` value. A `quadrantChart` point label (inside
a `pre.mermaid` fence, diagram source) stays prose: the fixture's own two overlong labels are the
only instance in the repo and exist to exercise `overflow: visible` (see Diagram sizing), so a length
gate would have to exempt its only subject and assert nothing. **Some obligations stay prose**: writing a gate that skips its only subject reports green about a question it never asked.

**Three things stay open, none a measurement**: `--orange` carries seven roles (the `mark`
wash, syntax numerals/constants, the `aside`/alert bar, `.markdown-alert-title`, `.unverified`,
`.verdict-partial`, `:target`): every alternative trades one hue collision for another, and a move
would break the "orange arrival cue reads distinct from the link-blue focus ring" reasoning
elsewhere. Five accents let their chroma fraction float in dark, high contrast and print (above); light mode is banded. The high-contrast set is
gamut-compressed and text mitigates it (above).

### Forced colors

**Forced colors suppresses shadows.** Anything whose only boundary was a shadow needs a border
instead; the print block's inset-shadow trick can't be reused (an inset shadow is still a shadow).

- **Semantic chips outline themselves**: `code, kbd, .verdict, .badge { border: 1px solid
  currentColor }`. State survives in the chip's own text (`PASS`/`PARTIAL`/etc); the border restores
  the boundary, not the meaning.
- **A code BLOCK is not a chip.** `pre > code` is `display: inline`, so the chip border fragmented
  across every code-block line into three broken boxes. `pre code { border: none }` undoes it; `pre`
  keeps its own accent bar, which forced colors already preserves.
- **Tables carry a real border** (`table, th, td { border: 1px solid currentColor }`), or the outer
  rule, header shading and inset header rule all vanish, leaving no frame and no header distinction.

Fills inside a table still flatten, left alone deliberately: the mode restores the grid, not the tint.

**This block's coverage is structural, not a color, so a pixel check cannot see it.** `render-modes.py`'s pixel assertion (checking
`--surface` painted) can't transfer here, since forced colors means the sheet's colors stop deciding
anything. So it's gated on **structure** instead, in `.github/script-probe.py`: the condition is
rewritten to `@media all` in a scratch copy, and seven assertions read computed styles an edit here
actually breaks (chip outlined, table/cell outlined, block `code` not outlined, `pre` keeps its bar). **A mode whose correctness is not a color needs a structural gate, not a pixel
one.**

## Form follows role

Three families were drawn the same way and meant different things; **form now separates them so the
shape carries the role and color is free to mean one thing.**

**A filled chip is a state; an outlined chip is a label.** `.verdict-*` keeps its fill (pass/partial/
failed/N/A are states of a claim). `.badge` is `--label` text with a `currentColor` ring, no fill: it had been three tier fills, which told the reader tier 3 was "failing" on a green-to-red ramp when
tiers are ordinal, not health states. `.badge-t1/-t2/-t3` are not removed, just carry no
declarations. **What that trades away**: tier is no longer scannable at a glance, but the text always
carried the level. **Three steps of one new hue was costed and rejected** (three more `:root` tokens
plus three print overrides, and the free hue gaps are too narrow to read as three colors at chip
size).

**A border means interactive; an accent bar means passive block.** `.scorecard` was bordered
identically to `details`/`.nav-group`/`.nav-list`/`.filter-box`/`.mermaid-zoom`, so a data panel and
a button read as one kind of object. `.scorecard` now takes `border-inline-start`. **Every remaining
bordered box in the sheet is something you can click, type in, or open.**

**`--green` carries two reading roles, accepted:** inline `code`, which ties to the green strings of the editor themes (see the slot map decision), and the status roles `.verified`, the passing verdict and the tip alert. Form separates them: code sits on a chip, status is spelled out. **Focus is one cue everywhere, the `--link` outline**; hover may add a color, but focus adds none.

**Three prose accents carry two or three roles each, accepted:** `--pink` (h1, th), `--purple` (h2,
`pre` bar, `::selection`), `--orange` (aside bar, `.unverified`, `.verdict-partial`). Only `--orange`'s overlap
is visible to a reader; the other two pairs are separated by form (a heading vs. an italic small
header; a heading vs. a 3px bar and a selection fill).

**The hue budget is spent.** A new role takes an existing accent **plus a different form** (weight,
bar, ring, fill), or a diagram role takes `--data-1..4`. A new hue is the last resort, and reusing one
for a third prose role needs a line here explaining why the two won't appear together.

## Borrowed components

Six components plus one page-wide texture were adapted from factory.strongdm.ai's product pages:
structure only, no color, every component reusing an existing token under the hue-budget rule above.

**`.kicker`** (eyebrow pill) reuses `--link` and the `oklch(from … / alpha)` pattern `--highlight`
established: no new token for a tint. A document-status use picks the color already scoped to that
state rather than adding a seventh accent. **Tint sits at 8% alpha, not 12%**: 12% pushed `--link`
text on a `--link`-tinted background under the 4.5:1 floor in light mode (4.47:1); 8% clears it with
margin.

**`.tag-dot`** (`::before` circle) paints `currentColor`, carrying no color of its own, so it can't
reopen the rejected tier-ramp above. **Belongs on an empty element, never one that also holds the
label**: `currentColor` recolors sibling text too, and the first fixture draft measured 3.45-3.53:1
painting a label directly.

**`.live-dot`** (the sheet's first `@keyframes`) reuses `--green`, the existing "healthy" role.
`prefers-reduced-motion`'s global animation-duration zero already freezes the pulse for free. No
print override needed (paged media runs no CSS animation regardless).

**The pulse is two beats and then still, not a loop.** It ran `infinite` from v1.33.0, where
`.live-dot` landed, through v1.50.4. WCAG 2.2.2 Pause, Stop, Hide is Level A and asks for a
mechanism to pause, stop or hide anything that starts on its own, outlives five seconds and sits
beside other content: an endless blink has to be stoppable, and `prefers-reduced-motion` is not that
mechanism. It only reaches a reader who has already set it, and the criterion asks the page for the
affordance. `animation: live-pulse 2s ease-in-out 2` runs four seconds and lands on the dot's resting
opacity, so the criterion never engages. **`@keyframes live-pulse` ends at `opacity: 1`, not at
`0.4`**, because an iteration that finishes on a value other than the element's own snaps when the
animation stops, and a visible pop is a worse artefact than the loop it replaced. **Do not set the resting `opacity` to `0.4` instead**
to dodge that snap: `--green` at 40% alpha over `--surface` drops the dot under the 3:1 graphic
floor it currently clears at 7.36:1. **Do not restore `infinite`,** and do not reach for a pause
button: this is decoration beside a word that already states the status, so making it finite is the
whole fix, and a control would be a second piece of chrome for nothing.

**`.icon-list`/`.icon-chip`** takes color from an inline `--icon-color` per `<li>` (the
`--timeline-date` convention), keeping the component color-free by default. **The glyph itself is
fixed `--on-surface`, never `--icon-color`**: a same-hue glyph on its own tint measured as low as
3.35:1 dark and failed outright in light mode for all four demo hues, where `--on-surface` measures
8.06:1+. **The `.icon-chip` glyph is `aria-hidden="true"`**, since it always sits beside a visible
label (unhidden, a screen reader announces the initial and then the title right after it, twice).
`.step-node` is the opposite case (no adjacent label) and keeps its letter as real text.

**An `.icon-list` row never breaks its title from its detail with `<br>`.** `br` is for line breaks that
are content (a poem, an address), so `.icon-list strong` is `display: block` and the CSS makes the break.
A `cite` marks the title of a standalone work. A file path and line is `<code>`.

**A step chain names its steps in the prose that introduces it, and every `.step-arrow` is
`aria-hidden="true"`.** A node is a circle with room for one character, so the words can't go inside
it: bare letters (`S`, `I`, `O`, `V`) decode to nothing for any
reader. **Do not answer this with a visually-hidden label class**: the sheet has none, and adding
one turns a problem one sentence of prose already solves into a payload API.

**`.step-chain`/`.step-hop`/`.step-node`/`.step-arrow`** is a linear process strip for a flow too
trivial for Mermaid (three or four stages, no branching): not a Mermaid replacement; any graph with
a branch or loop still belongs in `pre.mermaid`. Same `--icon-color` convention as `.icon-list`,
**with one exception: `.step-node`'s `--icon-color` takes a prose accent, never a `--data-*` slot**: the node fills at full strength under real text (`--surface`), and the ramp is only checked at the
3:1 non-text floor (measured 3.45-3.60:1 there). `.tag-dot`/`.icon-chip` may still carry `--data-*`
since neither puts text on the fill. **Only a full-strength fill under real text is the problem**: check the distinction before adding a fifth component to this convention; check 9 gates the
permitted set, `CONTRACT.md` § 2 states the consumer obligation. **Every node but the first is
wrapped with its leading arrow in one `.step-hop`**, so a flex-wrap can't strand an arrow on one line
and its node on the next with no visible connector.

**`.layer-stack` is an ordered path of layers, and `table.matrix` is a coverage grid.** A `.layer` holds a name column and a `.layer-cards` column in one `flex-wrap` row, so a narrow measure stacks the name over the cards with no breakpoint. The CSS draws the arrow between layers in the grid gap. **An optional card is dashed and also says "Optional" in its text**: a dashed border alone does not survive forced-colors mode. `.layer-end` inverts `--on-surface` and `--surface` and carries an explicit `print-color-adjust`, because a print background that drops leaves `--surface` text on white. In `table.matrix`, an empty cell holds a real muted `·` rather than a blank, the first column sticks, and the dot takes a prose accent. **Do not shade a matrix cell by its count**: a shade reads as a score, and the counts are never summed across a row. A magnitude belongs in `table.bar-chart`. **Do not rotate matrix headers** at five or six columns, because wrapping is enough. A grid wide enough to need rotation is a separate component, not a `table.matrix` option.

**`table.heatmap` is the wide grid: rotated headers, band rows and a state per square.** Column headers rotate with `writing-mode: vertical-rl` plus `rotate(180deg)` on an inner `span`, so the box takes real height and nothing overflows (SVG or transform ink outside a box does not create scroll). Bands are a first header row of `colspan` cells. A `span.hm` encodes its state by shape, never by hue alone: `full` fills, `part` fills the lower part, `hatch` stripes, `ring` outlines. A row's squares are never summed. **Grounds the palette gate does not reach:** `.hm` paints `--purple` over `--code-bg` (computed from the oklch tokens: dark 4.21, light 5.00, contrast 7.24, print 4.64, all above the 3:1 non-text floor), and `.layer-end` inverts `--on-surface` over `--surface`. `.github/palette-check.py` gates neither pair. **Every `span.hm` carries `role="img"` and an `aria-label` naming its state**, because a blank square conveys data and WCAG 1.1.1 asks for a text alternative. **Do not add arrow-key movement without the APG grid contract** (single tab stop, `role="grid"`, Home/End, edges): a plain `table` with hand-rolled arrows is a hybrid nobody tests. **Do not use 45-degree headers**: a rotated box outside its parent adds no layout width and clips.

**`blockquote.pull`** adds a large faint opening quote over the existing accent bar, opt-in since the
default `blockquote` is used densely for citations. Decorative, so it takes the same alt-text
convention as the outbound arrow.

**The film grain was removed in v1.57.0.** `body::before` painted a fixed, full-viewport `feTurbulence` texture on every page. It carried no data and no structure, which makes it the purest non-data ink in the sheet, and a reader checking a chart against its numbers gains nothing from it. **Do not restore a page-wide texture, behind a token or a class.** A decorative layer under every chart is the thing the Tufte data-ink rule exists to refuse.

**Four more factory.strongdm.ai patterns were measured against this repo's own decisions and left
out, not missed**: a `.cta-button` hover sheen/lift (this repo already decided hover wants no motion,
see Interaction states); a `.glass-card` `backdrop-filter` blur (already rejected for the sticky
`th` case, and moot here with no busy background to soften); a `.section { min-height: 100vh }`
one-idea-per-screen layout (opposite of the settled dense-reference-page decision); an
absolute-positioned JS nav dropdown (`details.nav-group` already does this with no script).

**`.kicker`, `.icon-chip`, `.step-node` join the forced-colors border list** (all three carry their
whole shape through fill alone). **`.tag-dot`/`.live-dot` take `background: CanvasText` there, not a
border**: both are round and empty, so a border would ring nothing; a render showed any author
background (even `currentColor` on an empty `::before`) resolves to Canvas under forced colors, so
the dot doesn't flatten, it vanishes without this. `.verified`/`.unverified`/`.correction` need no
override: they color a glyph forced colors keeps drawing, so they only lose a hue, not their content.

**A sticky element does not take `backdrop-filter` blur**: the sticky-`th` decision above (opaque
background required) already rules it out; blur over an opaque layer is a no-op.

## Card frames

**A frame is four corner ticks, not an enclosure.** `.frame` draws two 14px marks at the top-left
and bottom-right and two 8px dimmer marks at the other corners, in `--rule-light`. `.frame-link`
draws the same marks in `--link`. Neither adds a border, a fill, or a shadow: put the class on a
block that already has a border, and `.scorecard` and the other bar-only passive blocks stay
bar-only. The neutral marks use `--rule-light`; the interactive ones reuse `--link`. No new token
and no new hue.

**`details:not(.deep)` takes the link ticks by default.** The sheet already gives that element a
border for the same reason, so the marks restate "openable" rather than invent a second meaning.
`details.deep` is a disclosure tier with no border and stays unmarked. An `input.filter-box` cannot
carry a pseudo-element, so the search box keeps its focus ring and no ticks.

**`.hero` takes the notched hairline, and only `.hero`.** `.hero::before` redraws the tile's one
rule with a 15px chamfer at the top-left. The element's border turns transparent so the two cannot
double, and the ring takes a subtle `--rule-light` to `--rule` gradient so the opposite corners are
not flat. The notch is a cut in the border, not a line drawn over the photograph: a mark whose
legibility depended on a consumer's file is the objection that keeps headlines off image tiles.
This is the one place the game-UI silhouette ships, because a media frame already means "this is a
figure"; it is a form of existing ink, not a second object. It stays neutral.

**The clip lives on the pseudo-element, never the card.** `clip-path` on the card would clip a focus
outline at the edge and turn the card into a containment box, the same objection that keeps the
image radius off `.hero`. The ring is `padding: 1px` plus two mask layers with
`mask-composite: exclude`, so the notch is cut without touching content or focus. A render confirmed
the 2px `--link` outline at offset 2 still draws outside the frame.

**Mask fallback is `@supports`.** The ring sits inside
`@supports (mask-composite: exclude) or (-webkit-mask-composite: xor)`. Without it the tile keeps
today's rectangular border and no notch, rather than painting a solid one-pixel block from an
uncomposited mask. The tick vocabulary is gradients only and needs no fallback.

**Forced colors and print.** Under forced colors the ticks take `CanvasText`, because an author
background on an empty pseudo resolves to Canvas otherwise. `.hero` keeps a `CanvasText` border
while the ring is hidden. In print the pseudos are hidden and `.hero` restores its `--rule-light`
border, so the notch is lost and the rectangle remains.

**Rejected, not missed:** an SVG `border-image` frame (a data-URI SVG cannot inherit
`currentColor`; a render drew it black, so it would need a baked palette per mode, the Mermaid
problem); an SVG mask with a nine-slice (no `mask-border`); the layered panel with an inset second
rule, gradient fill and top highlight (too much non-data ink, and the film grain was removed for the
same reason); an outer glow (drops in print and forced colors, and it is decoration); a header tab
or "Solo" ribbon (`.kicker` and `.badge` already label content, and a frame carries no label).

## CSS charts

One component draws a chart from ordinary markup, `table.bar-chart`: CSS only, no script, no CDN, no
build step. Two more share its rules: `dl.meter` draws a value against a limit, and `td.dot` draws
the dot plot variant. A time series is a Mermaid `xychart` line (the existing hard-offline CDN exception).

**The pie was removed in v1.57.0, and a Mermaid `pie` fence now renders in Mermaid's own colors.** Tufte's objection stands: a reader compares angles and areas badly, a four-slice ceiling is all the ramp's lightness could carry, and Mermaid's legend cannot be replaced by direct labels per diagram. The theme variables, two checks and fixtures that held it up cost more than a part-to-whole share is worth when `table.bar-chart` draws the same shares as ranked bars with every value in the cell. **Do not restore a pie theme, behind a token or a class.** The radar and the treemap stay as second readings of a table (see Tufte's chart rules).

**Values are text in the markup, always**: a chart is a second reading of numbers the page already states (`CONTRACT.md` § 2 obligation). A ranking, a part-to-whole share or a magnitude comparison is `table.bar-chart`.

**The bar chart is a table with a class, and the band paints inside the cell holding the number**
(an empty cell was rejected: it would make the graphic the only carrier of the value). **A text-free graphic cell is allowed only when its end values sit as text beside it and the whole series sits in the markup** (`data-values`), which is how the sparkline stays inside this rule.

- **The band is a 0.3-alpha wash of `--data-1`, never full strength** (full strength under text is
  the `.step-node` trap; text on it measures about 3.5:1). Check 12 measures the actual composite
  rather than restating the alpha; the first floor failure appears at 0.5.
- **Every band is one hue; a per-row `--bar-color` was tried and reverted.** At 0.3 alpha the four
  washes land within Lc 2 of each other (1.00-1.13:1 band-against-band) while the legend dot at full
  strength reads 7.39:1: no alpha fix exists (even 0.4, check 12's cap, still leaves Lc 3). **Do not
  reintroduce a per-bar color property**: it can't deliver the category key it implies, and as an
  inline hook it also invites a prose accent onto a neutral number. The row label carries the
  category.
- **The bar cell takes `inline-size`, not `min-inline-size`**: Chromium's auto table layout doesn't
  size a cell from `min-width` (measured: an 8rem minimum still produced a 130px column).
- **Background longhands, never the shorthand**: `tbody tr:hover td` sets the shorthand at lower
  specificity than `table.bar-chart td.bar`'s two classes, so a shorthand there would delete the
  row-hover fill on exactly the rows with a bar.
- **Direction costs one override**: `[dir="rtl"]` flips the gradient's `background-position`, since
  neither a gradient nor `background-position` takes a logical direction keyword.

**`dl.meter` is the progress gauge: a value against a known limit, drawn on the list itself.** The
label is `dt`, the value is text in `dd.v`, an optional gloss in `dd.s`, and `::after` draws a
0.375rem track ringed in `--rule` with the fill sized by the same `--bar` convention `td.bar` uses.

- **The fill is full strength `--data-1`, and no state hue exists.** No text sits on the band (the
  sparkline's allowance). A state such as full or paused is data the text already carries, and the
  per-row chart color ban covers meters: spell the state beside the value, and compose the existing
  `.verdict` chip where a page wants a state pill. **Do not recolor the band per meter.**
- **The track is a 1px `--rule` ring, and a `--code-bg` track was rejected**: the extent is required
  information, the thing that makes a fill readable as a share of a whole, and the rule tokens are
  the ones held at the 3:1 graphic floor. `--code-bg` sits under it against `--surface`.
- **The band sits on the `dl`'s own `::after`, not inside the value cell.** The meter is not a table
  cell, and the value stays text in `dd.v`, the sparkline's exception shape: a text-free graphic
  with the number beside it. The probe reads the pair and the painted width.
- **`--bar` states its `0%` fallback in the reference**, the consumer-supplied token rule.
- **Stacked meters align by construction, and a container was tried and deleted.** Every
  `dl.meter` is a full width grid with `[1fr | max-content]` tracks, so the value track hugs the
  same right edge in every sibling without any wrapper. A `div.meters` container with shared or
  subgridded tracks rendered identical to the plain stack and added a second component surface, so
  neither shipped. The probe asserts the alignment of sibling meters.
- **Forced colors needs no rule**: the band drops exactly like `td.bar`'s, the value is text, and
  the track's own 1px border survives as CanvasText, the same structural story `.hm`'s added
  border tells. Print takes the `print-color-adjust` pin, same as the bar band and the sparkline.

**`td.dot` is the dot plot variant, the entry Tufte's chart rules once recorded as unbuilt.** Same
`table.bar-chart`; the dot draws full strength at the value's position on the shared scale, in its
own text-free cell, and the value states itself in the next cell as `td.num`.

- **The dot is a radial gradient positioned by `--dot-x`, not a `background-position`
  percentage.** A percentage position resolves against box minus image, so a fixed-size dot at
  `var(--bar)` lands short of its value by up to the dot's own width. A gradient's own `at` resolves
  against the box, so the center is exact.
- **The scale is inset by the dot's radius** (`background-size: calc(100% - 0.48em)` positioned
  `0.24em`). On the raw cell, a dot at 0% or 100% clipped half outside the cell edge, rendered and
  rejected; the inset keeps every position whole, and the skew it costs at the quarter guides is
  under the dot's own width.
- **RTL flips one custom property and the position list**: `--dot-x: calc(100% - var(--bar, 0%))`
  and the zero rule moves to the right edge, the same shape as `td.bar`'s override. The guides are
  symmetric and need no flip.
- **The guides and the zero edge are `td.bar`'s, verbatim**, so both readings share one scale
  language. `--bar-guide` is redeclared on `td.dot` rather than inherited through a widened
  selector, so the settled `td.bar` rule stays untouched.
- **Full strength is the sparkline's allowance** (no text under the mark), and the text-free cell is
  the same exception (the value sits beside it). The probe reads the pair and refuses text in the
  dot cell.

**The bar band paints through a background image, so print and forced-colors both need a pin,
verified by rendering rather than reasoning.** Print drops background graphics by default (verified
via `print_background=False`), so `table.bar-chart td.bar` takes `print-color-adjust: exact` (check
12 holds it). **`.tag-dot::before` needed the same pin**: a legend's dots vanished on paper without
it, costing the legend's whole key, found by reading a printed PDF. `forced-colors: active` computes
`background-image: none` on its own (verified), so the bar table needs no rule. **Never answer a forced-colors case with `forced-color-adjust: none`**: it overrides the reader's own accessibility setting for a graphic whose numbers the page already
states.

**A time series is a Mermaid `xychart` line, and a sparkline is the word-sized answer (see Tufte's chart rules).** Nothing in CSS draws a line. The old reason, that `xychart` could not be themed, was wrong (see [Diagram types](#mermaid)).

`samples/dark-charts.html` carries two bar tables (share of whole vs. share of the largest value, the
convention that makes an unlabelled axis honest) plus the meter, the dot plot, the sparkline, small
multiples and line chart.

**Bar cells use neutral quarter guides behind the value band.** The guides show the bar scale, while
text remains the source of each value. Do not use guides to encode categories or remove the text
values. **Guides draw at 25, 50 and 75 percent only, faint, with a strong 1px baseline at the zero
edge.** The axis edge and the grid carry two weights, as on a printed chart. Do not add a guide at
100 percent (it drew a second border on the cell). **Row rules stay scoped to `.evidence-table`** so
they structure a findings summary without changing every table: a strong rule under the header, a
hairline between rows, and none after the last row, since the table's own bottom rule closes it. The
first column of that table is bold. Do not add zebra stripes.

**`tfoot td` takes a strong rule above it and weight 600**, so a total reads as a total in any table.

**`td.bar.lead` marks one emphasis row by weight 600 only.** A different hue or a higher band alpha
was rejected: the first is the per-row color this section already bans, and the second falls outside
check 12, which measures one alpha. Do not add a color to `.lead`.

**A delta column is an ordinary `td.num` beside the bar cell, not a component.** A multiple such as
`×1.6` against a prior run is text in a right-aligned cell, so the number states the comparison and
no reader has to subtract two bars. `th.num, td.num` already right-align, and the fixture
(`samples/dark-charts.html`, search `Versus prior run`) rendered in dark and light with no CSS change.
Borrowed from a source-control post whose bar figures carried a bold `×25` column at the right edge.
**Do not add a delta class, a color for "faster" or "slower", or a second bar for the baseline.** Two
series are the per-row color this section already bans, and a hue on the multiple invites a prose
accent onto a neutral number.

**`.stat-strip` is a `dl` of `div` groups: `dt` label, `dd.v` value, `dd.s` gloss.** Cell borders
overlap by 1px through negative margins, not a gap on a colored ground, because forced colors resets
backgrounds and the dividers would vanish. Do not put a shadow or a card fill on it.

**A caption's `.label` is a small-caps line naming what the figure is, above the sentence on how to
read it.** `.chart-takeaway .more` is its second tier. Both are opt-in spans.

## Tufte's chart rules

**This section records which of Tufte's chart principles the template follows, which it adds, and
which it declines, each with a reason.** The prose-measure decision is separate and closed (see Width
and measure).

**Followed.** Chart marks use `--data-1` only (the bar band, the sparkline, the `xychart` line); `--data-2` to `--data-4` serve `classDef` fills and legend dots, and a chart that needs a second hue has to earn it. Values are text in the markup, so the graphic is a second reading. Guides use two
weights, faint grid and strong baseline. Row rules are scoped to `.evidence-table`, with no zebra
stripes, shadow or card fill on a chart. A caption names the figure, states what the number is a share
of, and carries a source line.

**A bar that disagrees with its number is a lie factor above 1, so the probe reads the pair.**
`.github/script-probe.py` (the `fidelity` run, on `samples/dark-charts.html`) checks that a `td.bar`
cell ending in `%` draws exactly that `--bar`, and that a bare count draws its share of the column
maximum; that a `td.dot` states the same pair with its following `td.num` and holds no text itself;
that a `dl.meter`'s `--bar` equals its `dd.v` percent and its band paints at that width; and that
sibling meters align their value columns. **It reaches the fixture only.** A consumer's page is
never read, so `CONTRACT.md` § 2 stays
the consumer obligation. The probe was mutated (a wrong `--bar`, a wrong `--h`, a wrong dot
position, a wrong meter band, a broken meter grid) to confirm each
fails.

**`span.spark` is the sparkline: `i` columns sized by `--h`, one zero baseline, one hue.** It answers
trend over time inside a table row, where a Tufte word-sized graphic belongs. **Columns, not a line**:
CSS draws a column from one number, and a line needs path coordinates. The full time series is the `xychart` line. **In a table every column stands on zero and every row shares one
scale**, stated in the caption, because a min-to-max stretch turns noise into a cliff. **`span.spark.fit` is the opt-in that does stretch**, for a sparkline outside a shared-scale table (a sentence, a margin note). Its columns run from 10 percent at the series minimum to 100 percent at the maximum, the 10 keeping the lowest column visible, and its baseline turns dashed so a reader sees the bottom is not zero. The probe checks the stretch and refuses a `fit` inside `table.bar-chart`. Use it when shape matters more than size. **The final
column is `--on-surface`, a neutral**, so the latest value is the mark found first without a second
hue. The graphic carries no text, so full-strength `--data-1` is allowed here (the `.step-node` trap
needs text on the fill). **The whole series is a `data-values` attribute**, a comma list the probe reads, so a middle point is checked and not trusted. Screen-reader naming is out of scope for this repo. The first and latest values flank the sparkline in `td.num` cells (First, Trend, Latest), so the end value sits at the line's end. The probe checks every column against its label on one shared scale, and the ends against the cells.
**`block-size` is `1.2em`**, so the graphic fits a line box inside a sentence and inside a `.marginnote` (line height 1.4). At `1.5em` it grew the margin-note line, which the probe now asserts. **Order rows by the latest value unless the rows have a natural order.** **Do not add a per-column color, a gradient, or a value label inside the
columns.** The final column stays `--on-surface`, a neutral, and is deliberately the loudest ink in the cell. Forced colors sets the fill to `CanvasText`, print takes the same `print-color-adjust`
pin as the bar band.

**`div.multiples` is small multiples: a wrapping grid of ordinary `table.bar-chart` children.** The
shared scale is stated once above the grid. **The first panel carries the row labels, and later panels have none**: their `File` header and label cells are deleted, and each later panel takes `margin-inline-start: var(--multiples-label)` (8rem, the first panel's label column) so its bars line up with the first. Every panel keeps a `Share` header, so the header rows match in height. Captions are `display: block` here, so a caption wraps at the panel's width rather than the narrow bar column. Each panel keeps its own caption, values and source. A label longer than 8rem wraps in the first panel. **A panel is not self-standing, by decision**: Tufte labels once. **Do not restore the labels as hidden or transparent text.**
**Do not add a panel class, a shared legend component, or a per-panel color.** Panels differ by data,
never by hue.

**A radar chart or a treemap is a second reading of numbers the page states, the same rule as any chart:
the values are text.** Both ask a reader to compare angles or areas, and a radar's area changes with axis order. The
fixture says so beside each fence, and `CONTRACT.md` § 2 requires a table of the same values.

**Declined, with the cost recorded:**

- **Slopegraph.** Its point is a shared vertical axis across every row. A per-row mini-slope in a table
  cell loses that axis, so it would draw direction and imply a magnitude. A sparkline plus a
  `td.num` delta states the same before and after.
- **Range-frame and dot-dash axes.** They need axis ticks placed at data values on a drawn axis. The
  template draws no axis (a bar's guides are fixed at 25, 50 and 75 percent), so there is nothing to
  frame. Authoring the ticks needs SVG a generator cannot emit.
- **A line sparkline in inline SVG.** Mermaid `xychart` draws the full time series, so a second line form would need its own CSS, forced-colors rule, print pin and probe for a gain of a few pixels.

## Image tiles

**A tile is a card with the text below the image, never on it.** A headline painted over a
consumer's photograph is readable only through a scrim, and the contrast that scrim yields depends
on the file the consumer supplies, so no check in this repo can reach it. A caption under the image
keeps every string on `--surface-alt`, a ground check 5 already measures against all three text
tiers in all four modes. **Do not add an overlay variant**: it would want a new token pair with its
own floors and an obligation nothing here can verify, which is the objection that keeps a `C4`
diagram and a mood face off this palette.

**The image carries the radius, not the card.** An `overflow: hidden` card is the shorter rule, but
it clips a focus outline at its own edge and turns the card into a containment box. Rounding the
image's top two corners costs one `calc()` and leaves the call to action's outline intact.

**`aspect-ratio` is the component's whole job.** The sheet's `img { height: auto }` alone lets a tile
collapse to zero height until the file arrives, so everything below it moves; a reserved box is what
a hero needs and what the audit in `AGENTS.md` asks of every image and embed. `object-fit: cover`
then crops rather than distorts, which matters because the consumer supplies the file and the sheet
sets one `21 / 9` box for all of them. **A consumer wanting another shape overrides `aspect-ratio` in
its own unlayered rule**, which outranks this layer, rather than reaching for a second tile class.

**The `alt` is the consumer's.** A stylesheet can size an image and cannot describe one; the fixture
carries a real one and no rule here can supply it, the same limit that leaves `accTitle` on a
Mermaid fence to the generator.

## Progressive disclosure

Two components: `nav.toc` (on-this-page index), `details.deep` (collapsed detail
tier).

**`nav.toc` marks links with a dotted `border-block-end`, not an underline.** The underline-only-mark
rule (Links) holds for prose; a standalone index is a list of links and nothing else, so the dotted
rule is its marker (`prefers-contrast: more`'s underline bump can't reach it, outranked by
`nav.toc a`).

**The index runs two columns above 600px, one below**: at 320px two columns left each entry about
68px and wrapped titles to five lines (matches `.col-2`'s breakpoint). **The print override targets
`nav.toc ol`, not `nav.toc`** (`columns` on the wrapper does nothing to the list inside it).

**Both components use logical properties only** (`border-left`/`padding-left` would keep the index
rule and list indent on the left in RTL while prose flipped).

**Neither component names a font of its own.** The first version set `font-family: var(--sans)`, a
token `:root` never declares, resolving to the inherited serif either way. The sheet ships two faces
(body serif, code mono); a third is a decision this section doesn't make. **Do not reintroduce the
token without declaring it.**

**The summary triangles are decorative and once reached the accessibility tree** (`<details>` already
exposes its own open state, so the marker only added a spoken "black right-pointing small triangle").
Same `content: "…" / ""` alt-text convention as the outbound arrow.

**`details.deep > summary` kept `user-select: none` until v1.51.0 and does not any more.** The
declaration arrived with `list-style: none` as the usual pair, but a `<summary>` holds the tier's
visible label, so it made that string unselectable and stopped a drag that began on the summary from
extending into the content it discloses. It bought nothing: removing it changes no toggle behaviour,
because a double click fires both clicks either way. **Do not put it back**, on any element that
carries text a reader might want to copy, and not on `details.nav-group > summary` either.

**`nav.toc` paints a composited ground, and check 14 gates it**: the index background is
`color-mix(in oklab, var(--surface-alt) 60%, transparent)` over `--surface`, which lands between two
measured grounds. Earlier releases left it as prose, because `--muted` cleared its floor against both
ingredients and the gap was honest rather than a check that could not see the mix. Check 14 now reads
the fraction and the token out of the rule and re-derives the composite in every mode, in the same
gamma-encoded space checks 10 and 12 use; the tightest pair is light `--muted` at 4.83:1 against the
4.5 floor. The model reproduces the rendered pixel (`#22232e` in dark, measured on a canvas). **Do not
replace this with a hand measurement**: a later nudge to the fraction or to either token moves the
pair under its floor with nothing re-deriving it. Hover text on this ground is `--purple-bright`,
whose floor against `--surface-alt` check 10 already holds, and the composite sits between
`--surface` and `--surface-alt`.

**`nav.toc` clears floated notes and caps its width at `38rem`.** A `.sidenote` or `.marginnote` stack can extend past its anchor paragraph into the next block. A float shortens line boxes, not the block box, so the index must clear the stack. Its `ol` forms a block formatting context because `columns: 2`; `nav` does not. **Rejected: `display: flow-root`**, which would let the index sit beside a note and compress its two-column list. Keep both `clear` declarations and the width cap. Do not add auto inline margins, expand the ground across the article, or make this a consumer opt-in. The fixture has floated notes before the index, and `.github/script-probe.py` checks width and clearance.

**Hover on both components sits inside `@media (hover: hover)`** (outside it, a tap on a touch device
leaves the affordance stuck in its hover state: see Interaction states). **Both components carry a
fixture instance**, without which no mode render and no forced-colors sweep draws them.

**Every `var()` here resolves to a declared token or carries a fallback.** Six references resolve
outside `:root`, all deliberate: `--tree-step`/`--bar-tint` are declared on the component that reads
them; `--bar`/`--icon-color`/`--natural-width`/`--timeline-date` are consumer-supplied with their own
fallback in the `var()`. `--sans` had neither, which is what made it dead. **A new consumer-supplied
token states its fallback in the reference.**

## Editor themes

`themes/` shares the palette; the **slot map** (which token paints which syntax class) is a separate
decision. **Prose logic does not transfer to an editor**: in prose, sparse low-chroma color reads as
restraint; in an editor, where almost every glyph carries color, the same chroma reads as wash.

**`--label` is the document's caption tier, not a code tier.** Punctuation, parameters and both field
kinds on it would collapse a buffer into one blue-gray band. Punctuation sits at `--on-surface`
(matching upstream Dracula); parameters at `--orange`; `--label` keeps only legitimately secondary
instance/static fields.

**Types cannot sit on plain `--purple`** (the dimmest accent) despite being C#'s highest-frequency
token: they use the existing `.bright` lift, not a new placeholder or palette change.

**Three alternatives (closer to Dracula's own slot map: functions to `--green`, strings to
`--data-4`, numbers to `--purple`) were rendered and rejected**: `--data-4` reads olive not yellow at
this chroma, and moving strings off green breaks the one cross-medium tie the theme has (inline
`code` is also green).

**Do not answer "the theme looks washed out" with a chroma raise in `:root`.** Every contrast-budget
ratio was measured against those values, on every published page. A dim-reading theme is a slot-map
problem first. Verify against the **generated** `.icls`, not the template: placeholders hide which
hex actually lands.

### Light and dark parity

**Rider, Zed, Ghostty, iTerm2, VS Code, CotEditor and Passenger ship a light variant**, projected
from the same `prefers-color-scheme: light` override the page itself uses. opencode and tmux stay
dark only: neither format has an appearance-switch mechanism to project a second palette into.
`.github/palette-check.py --dump` returns `{dark: {...}, light: {...}, christmas: {...},
light-christmas: {...}}` rather than one flat map, and `scripts/create-themes.nu`'s
`render`/`resolve` pick a palette per placeholder: bare `{{token}}` resolves against a template's
default scheme, `{{light:token}}` (or `dark:`) overrides that one placeholder regardless of default.

**Two shapes cover every format, chosen by whether the format's own schema holds more than one
appearance per file.** A format that does not (Rider's `theme.json`/`.icls`, VS Code's
`color-theme.json`, Ghostty's theme file, iTerm2's `.itermcolors`, CotEditor's `.cottheme`) gets a
second, separately generated file: same template rendered a second time with `--scheme light`, so
every bare placeholder in it resolves to light with no per-placeholder prefix. A format whose schema already
holds several appearances in one document (Zed's `themes` array, Passenger's `dark` and `light`
members) keeps one file: the dark theme object renders unchanged and the light one, alongside it in
the same template, prefixes every placeholder with `light:`. Do not invent a third shape for a
future target before checking which of these two its schema actually is.

**Rider ships a complete theme for each appearance, selected by hand**:
IntelliJ Platform themes are one appearance per `theme.json`, so `plugin.xml` registers a
`themeProvider` for each, and every light `.icls` inherits IntelliJ's built-in `Default` scheme
(`parent_scheme="Default"`) where the dark ones inherit `Darcula`. Every light `theme.json`'s four
`Checkbox.*` icon keys drop the `.Dark` suffix the dark copies carry, per JetBrains' icon palette
convention (a bare key is the light-icon asset, `.Dark` overrides it for the dark one). **The light
scheme inheritance and checkbox icons still need a rendered check in Rider.** Parsing theme JSON
and resolving its bundled XML resource do not verify either difference. Do not treat a headless
load check as visual verification.

**Passenger holds `dark` and `light` in one theme file, so one theme is one file, not a pair.**
Its format is a `name`, a `dark` object and a `light` object, and the appearance follows the
system. Each seasonal file carries that season's dark block and its `light-<season>` block, so both
appearances are present and the season itself is chosen by hand. The format also requires a
`passenger-themes.json` index at the source folder's root; `scripts/create-themes.nu` derives it
from the same `THEMES` rows that render the files, rather than keeping a second list that a new row
could silently outgrow. The theme writes the slot map Rider and VS Code already settled, not a new
one, and leaves the shape, fonts, background and layout to Passenger's own theme, because this
addition is about colour and seasons. **Do not split one Passenger theme into a dark file and a
light file**: its own schema switches with the system, and a dark-only file would throw away the
season's light palette. **Do not hand-edit `passenger-themes.json`**: it is an output.

**Each seasonal theme is another `themeProvider` rendered from that season's palette, and it does
not follow the date.** An IntelliJ theme cannot read the calendar, and a plugin that rewrote
the selected theme by date would override the reader's own choice. So `dracula-tufte-xmas`,
`dracula-tufte-chartreuse`, `dracula-tufte-st-patrick`,
`dracula-tufte-independence-day`, `dracula-tufte-poland`, `dracula-tufte-bois-jacques`,
`dracula-tufte-aurora`, `dracula-tufte-birthday`, `dracula-tufte-oktoberfest` and
`dracula-tufte-halloween` are picked by hand from the theme list, the way the light one is.
`scripts/create-themes.nu` renders each with its season name as `scheme`, which is the same
`--dump` key `.github/palette-check.py` derives for Mermaid's `init<Season>` set.

**Rider ships a light variant of every season as well**, so both appearances are available
in one plugin: the dark seasonal theme from the season's dark block, and a `-light` theme beside
it from `light-<season>`, which is the palette `.github/palette-check.py` already derives. The
light variant is a separate template rendered with that prefix, the same second-file shape VS
Code and Ghostty use for their light theme, because one `theme.json` still holds one appearance.
Both variants are selected by hand, and neither reads the date. Do not collapse the pair into one
theme, and do not project a light season from the season's dark block.

**Keep `since-build="223"` without an `until-build`.** The range includes Rider 2026.3's
[branch 263](https://plugins.jetbrains.com/docs/intellij/build-number-ranges.html).
Do not raise the minimum or add an upper bound just to support that release.
[Islands inheritance](https://plugins.jetbrains.com/docs/intellij/supporting-islands-theme.html)
is optional styling, not a loading requirement. Do not add an Islands parent solely for compatibility.
A native load check needs a Rider install that CI does not have. Keep it outside the contract gate
rather than report a pass for a check that cannot reach its subject.

**iTerm2 has no single-file dual mode**: a profile's "Use different colors for light and dark mode"
checkbox takes two separately imported presets, so `dracula-tufte-light.itermcolors` is a second
plist built by the same `render-itermcolors` function with `scheme: "light"`, not a field inside the
existing file.

**Every template-bearing target ships each season as a theme selected by hand.** That is Rider,
VS Code, Ghostty, CotEditor, opencode, tmux, iTerm2, Zed and Passenger. Most render it from that
season's dark block, so it stays dark-family even in light mode. A season variant is the same
dark-family projection the Christmas theme already used, repeated per season through the season
name as `scheme` (or as a placeholder prefix; `resolve` treats any palette name as one, so Zed's
single template holds `{{christmas:...}}`, `{{thanksgiving:...}}`, `{{st-patrick:...}}` and
`{{independence-day:...}}` objects beside its dark and light ones). **Do not make a theme follow
the calendar**, for the same reason it is not done for Christmas: a theme cannot read the date, and
a plugin that rewrote the selected theme by date would override the reader's own choice. A target
whose template carries no appearance name inside it (CotEditor, opencode) points its seasonal row
at the dark template rather than duplicating an identical file; the output name is the whole
difference. Ghostty and Rider keep their shipped `xmas` file names, and new seasons take the full
season name. **Rider and Passenger also ship a light seasonal variant.** Rider's plugin already
carries every appearance as its own theme, so a season lands as a dark and a light `themeProvider`
pair rendered from `<season>` and `light-<season>`. Passenger carries that pair inside one file,
as its `dark` and `light` objects. The other targets keep one variant per season, projected from
the season's dark block.

## Mermaid

### Init config

Use `theme: 'base'` plus explicit `themeVariables`. **Never `theme: 'dark'`**, which ignores this
palette entirely. **Pass hex, never `oklch()`**: the palette is a static hex map keyed by
`themeVariables` name, mirrored in `mermaid-palette.json`, CI-enforced. Mermaid 13 validates
theme values and drops a malformed colour with a warning, but the hex map is also what keeps every
mode and print in step.

**Mermaid 13 loads from `@mermaid-js/mermaid-max@13.0.0`.** Version 13 splits diagrams, plugins and
layouts out of the plain `mermaid` CDN entry into separate packages; `mermaid-max` is the official
bundle that pre-registers Mermaid 13 plus all first-party plugins and layouts lazily. It keeps
`htmlLabels: true`, the ELK plugin for an explicit `layout: elk` fence, and click callbacks
available with no extra CDN import. **`htmlLabels: true` is explicit in `initialize()`** because
`mermaid-max` ships the HTML labels plugin installed and off by default; v13 core draws SVG text
labels whose markup the stylesheet does not style. **`htmlLabels: true` preserves the v12 label
markup (`.nodeLabel`, `.html-label`, `foreignObject`) that the stylesheet and probe already
target.** **`look` is removed in v13**: passing it warns `LOOK_REMOVED`, and the theme family carries
the geometry instead. `theme: 'base'` is one of the classic themes, so it keeps the classic
geometry with no drop shadow; the new v13 default theme (`redux-color`) is neo geometry and is not
used here. **Layout is left unset**, so diagrams follow v13's default `layered` engine rather than
v12's bundled ELK default; the connections-map fixture still names `layout: elk` explicitly and
that resolves through the pre-registered ELK plugin (see [Large maps](#connections-map-layout)).
**Mermaid 13's lazy CDN ESM build requires ES2022 module support**: this template ships no polyfill
and states no browser matrix of its own. Its SVG output paints through `--mermaid-*` custom
properties and relative color functions (`color(from ...)`, `color-mix()`), so it shares the
stylesheet's relative-color browser floor recorded above.

**The separate `@mermaid-js/layout-elk` CDN import is dead weight**: `mermaid-max` pre-registers the
13.x layout package lazily, so an explicit `layout: elk` fence needs no second import or dynamic
`import()` beside `mermaid.initialize()`.

**`darkMode` belongs inside `themeVariables`**, not root-level: the theme reads its inputs from the
`themeVariables` object, and a root-level copy is not a theme variable.

**`fontFamily` and `fontSize` are the only non-color `themeVariables`**, none mirrored
into `mermaid-palette.json` (nothing there to catch). `fontSize: '1rem'` tracks the reader's root
size (Mermaid defaults to a hardcoded 16px). **`background` is inert** (swept across twelve diagram types,
never reaches output): correct by intent, not load-bearing.

**Theme the `note*` family explicitly**, or `Note over` renders at Mermaid's stock yellow, the only
light surface on a dark page. **`actorTextColor` is not needed and is deliberately absent**: a
`text,tspan` sweep that looks like a hidden dark layer is really one `<text>` wrapping one `<tspan>`
with no direct text child to paint. **Probe a `tspan`, not its parent `text`**, before adding this
back; a no-op themeVariable still costs two CI gates to keep in step.

**Pin the CDN to an exact version, never a range.** `nu scripts/maintain.nu cdn-pins` gates it for every inlined file and fails when a package named in `CDN_PACKAGES` is no longer loaded. `maintain.nu mermaid <version>` and `maintain.nu highlight <version>` rewrite the two script pins and regenerate. The font pins are edited by hand in the stylesheet.

### Label measurement

**`fontFamily` is set at both the config top level and in `themeVariables`.** The themeVariable
paints the labels; the top-level key is the documented integrator input and v13 also copies it
into the theme. **The measurement font is the render font, or the arithmetic is wrong.** v13
measures labels with canvas in the browser (or its built-in tables), and the HTML labels plugin
measures HTML, so a mismatch between the two copies would size labels from one face and paint
another. Per-key sequence font sizes changed nothing through 11.16.1: not the fix.

### Diagram sizing

Label size follows SVG scale, so both viewport extremes are the same bug.

**Wide end: `pre.mermaid svg` takes `width: auto`, not `width: 100%`**: stretching a viewBox SVG to
its container multiplies label size with it (a sparse graph renders labels larger than `h1`).
`max-width: 100%` still shrinks an oversized graph; `text-align: center` (in both layouts) keeps a
small one centered.

**Narrow end: below 600px the diagram renders at natural size and scrolls**, or diagram text would
render at half the size of the prose beside it. **`--natural-width` recovers the natural size CSS
otherwise can't**: with `useMaxWidth` default, mermaid writes `width="100%"` plus a real-size inline
`max-width`; `mermaid.js` copies that into the custom property. Two earlier attempts failed: plain
`width: auto` + `max-width: none` (an SVG with a viewBox resolves `auto` to its container, so labels
stayed small); copying inline `max-width` into inline `width` (broke the band *above* the breakpoint
with a page-level sideways scroll). The `!important` fights mermaid's own inline styles; the selector
repeats inside the media block since it needs both higher specificity **and** `!important`.

**`pre.mermaid svg { overflow: visible }` exists because some diagram types write a viewBox that
excludes their own content** (`quadrantChart`'s fixed viewBox with edge-centered point labels forced
this). Needed on `pre.mermaid` (or inherited `overflow-x: auto` clips the same content) and on
`.mermaid-overlay svg` (or zoom shows the same truncation it's meant to escape).

**The cost: a label outside its own viewBox is unreachable below about 690px (not 600px), and no
`overflow` value anywhere recovers it.** `overflow-x: auto` unconditionally was tried and reverted: strictly worse: SVG ink outside the root `<svg>`'s box is not scrollable overflow for any CSS
ancestor, so a scroller recovers nothing and instead *clips* content `overflow: visible` had at least
been painting into the page gutter. The zoom overlay doesn't rescue it either: it's proportional to
the SVG's own width, so the escape scales with the zoom (measured 69-105px lost at a 640px viewport): only shrinking the SVG helps, which would shrink every zoomed diagram, the one thing the overlay
exists not to do. **This is a consumer constraint, stated in `CONTRACT.md` § 2**, not a stylesheet
defect: the fixture's two overlong point labels exist to exercise this; realistic labels lose nothing
above 601px. Same defect class as `packet` (a Mermaid viewBox bug): take it when Mermaid
fixes it.

**A JS `refit()` growing the viewBox to `getBBox()` was tried and reverted**: fired from a
`MutationObserver` before flowchart `foreignObject` labels lay out, producing an enormous bbox. **One
CSS declaration needs no timing at all.**

### Zoom

**The clone is stripped of mermaid's own sizing**, so the overlay's CSS governs every diagram
identically (an inline `max-width` left in place would zoom in one layout and do nothing in the
other; the overlay sets `width`/`height`, not `max-*`).

**The zoomed diagram's halo is tinted from the scrim**, `oklch(from var(--surface-alt) 0.15 c h /
0.5)`: a pure-black shadow only looked right in one palette.

**The close mark honors safe-area insets** via `max()` against `env(safe-area-inset-*)` (not
verified on hardware with a real notch). **The ✕ is a pseudo-element, not a button**: the whole
overlay dismisses on click and Escape already closes it, so a button would add a second path to one
action and a needless focus stop.

`securityLevel` defaults to `strict`, sanitizing `click` directives away; a consumer sets
`window.mermaidSecurityLevel = 'loose'` to opt in. v13 gates click callbacks behind its
interactions plugin, which `mermaid-max` pre-registers lazily, so `loose` still opts in. The overlay
throws loudly when `#mermaid-zoom` is missing, rather than a bare `TypeError` pointing nowhere.

**Clicking a diagram opened nothing, on any fixture, until this was found.** A `data-*` "already
wired" guard is not safe against `cloneNode`: Mermaid clones the `<svg>` at least once during its own
render pipeline, the clone carries the marker attribute over, but a JS listener added with
`addEventListener` does not survive a clone, so the handler stays bound to the discarded original.
**The fix is a `WeakSet` keyed on the element itself**, not an attribute a clone can copy: a clone is
a different object and correctly misses the set; the same object on a later pass correctly doesn't
get a second listener. Confirmed with a real driven click, not a synthetic `dispatchEvent` (which
proves nothing about which element a listener is bound to).

**A node's own link must win over click-to-zoom.** The svg-wide zoom listener now checks
`e.target.closest('a')` and defers to the node's own navigation when the click lands on one: verified with a real click on a `click`-directive node (navigates, overlay never opens) against one
with no directive (opens as before).

### Diagram types

**`packet` is overridden in CSS.** Mermaid 13 now accepts `themeVariables.packet` (flat or nested),
but the stylesheet keeps its `.packetByte`/`.packetLabel`/`.packetTitle`/`.packetBlock` override
with `!important`: it paints from `--on-surface`, `--code-bg` and `--purple` in every palette
and in print without mirroring ten extra keys per palette. v13 draws packet paints as presentation
attributes and emits no injected style sheet, so the CSS still beats them; the selector also
carries bytes and print frozen tokens. **Verify a mermaid override by rendered pixels, never by
reading the exported SVG's own attributes or style block.**

**The `xychart` title is `--label`, the same tier as a `figcaption .label`**, so a bar chart and a line chart name themselves alike. **`xychart` is themed through `themeVariables.xyChart`, and the old "cannot be fixed" entry was wrong.** The nested `xyChart` object reaches the SVG: `plotColorPalette`, the title, axis label, axis title, tick and line colors, `dataLabelColor`, `legendTextColor` and `backgroundColor` all took effect when rendered on the pinned Mermaid. Both keywords, `xychart` and `xychart-beta`, rendered the same. The fixture and the docs use `xychart`, which is the keyword the current Mermaid page uses. **`plotColorPalette` carries one color, `--data-1`.** A second series would fall outside the palette and a legend is the only key Mermaid draws, so the chart is a single `line`, the Tufte case, beside a table of its values. The keys sit flat in `mermaid-palette.json` and nested in `mermaid.js`, which the existing key-by-key gate reads as written. `script-probe.py` asserts the line stroke is the palette hex (mutated to confirm it fails without the theme). **Size the chart so the y-axis ticks have room.** Mermaid draws a tick every 5 units on a 0 to 60 axis whatever the height, and at 300px tall the labels touched. The fixture sets `height: 360` in the fence frontmatter, which leaves about 22px per label. A shorter chart needs a wider range (0 to 100 ticks every 10). **Do not shrink the label font to fit**: the tick count stays and the labels turn illegible. **Do not give the chart a second palette entry, a legend, or a bar series beside the line.**

**`sankey` and `block` still default to d3's Tableau10 categorical scheme.** Mermaid 13 exposes
config keys for both, but the template sets none of them and no fixture exercises overrides. Left
alone: nothing puts a category fill beside body copy.

**A dashed outline marks a node the system derives instead of stores.** It extends the dashed edge
that already marks a conceptual connection: one line style, stated once in a legend node or in the
sentence above the fence, never as a label on every node. The mechanism is
`classDef derived stroke-dasharray:6 4` plus `:::derived` on the node. It sets no fill and no stroke
color, so `CONTRACT.md` § 2's ban on `classDef` hex does not apply and one line serves both
palettes. Verified by rendering `samples/dark-charts.html` and `samples/light-charts.html` (search
`Stored and derived`). **Do not give the derived class a fill.** That is the hex the contract bans on
a page that follows the reader's appearance.

**Four ideas from the same post were checked and declined.**

- **A monospace identifier inside a sans label.** Every diagram here is already monospace
  (`fontFamily` in `mermaid.js`), so there is no sans to contrast against.
- **HTML in a node label** (`<b>`, `<code>`, `<br/>`) to get that contrast anyway. Rendered, it
  corrupted the layout: the node drew twice and the label overlapped its neighbour. The measurement
  font and the render font diverge (see [Label measurement](#label-measurement)). Do not retry it.
- **Rounded elbow routing.** ELK already routes orthogonal edges with rounded corners in the
  default render, so there is nothing to set.
- **A record card component** (a header strip, key and value rows, a muted right-aligned tag).
  A plain `table` with `th scope="row"` and `td.num` already draws it. Rendered in dark, it needed
  no CSS. A new class would duplicate a table.

**`mindmap` was tried for the connections map and rejected.** Mermaid's own section coloring resolved
to literal black under `theme: 'base'` with this palette's dark `primaryColor` (an `hsl(_, _, 0%)`
Mermaid computes by hue-rotating off `primaryColor`), fixable the way `packet`/ELK clusters are. What
actually killed it: `mindmap` accepts no `accTitle`/`accDescr` at any indentation and rejects the
whole diagram (not just the directive) the moment either appears, a real accessibility regression
against every other diagram type here; and it has no equivalent to a legend, since a connection is
always a plain parent-child line with no per-edge line style. **Do not re-add `mindmap` on the
strength of a theming fix alone**: neither gap above is a CSS problem.

**`usecase` (v12.0.0+, keyword `usecase-beta`) needs no new `themeVariables`, and none were added.**
Actors and ellipses already resolve through `primaryColor`/`primaryBorderColor`/`primaryTextColor`/
`lineColor`, verified by rendering against both palettes. In v13 a `systemBoundary` renders with a
`cluster` class like a flowchart subgraph, and its background and border fall back through
`usecaseBoundaryBkg`/`Border` to `clusterBkg`/`clusterBorder`. The existing
`pre.mermaid .cluster rect`/`.cluster-label .nodeLabel` override (see
[Large maps](#connections-map-layout)) covers it for free. `samples/dark.html` carries a
`usecase-beta` fence with one `systemBoundary` as fixture coverage.

**`C4Context`/`Container`/`Component`/`Dynamic`/`Deployment` have no fixture here.** Mermaid 12
ignored the theme for C4 and painted its hardcoded defaults; v13 themes legacy C4 through the
shared theme. No fixture exercises it yet, so it is untested here: a consumer adding a C4 diagram
on this palette should verify contrast themselves (see [Fixtures are coverage](#fixtures-are-coverage)).

**Diagram text on the page ground (not a node fill) was invisible in print**: Mermaid fixes a
palette at init, and print is a media query with no re-render, so a dark-page-themed diagram kept
painting `textColor` at `#f8f8f2` while `@media print` turned `--surface` white (measured:
`quadrantChart` axis labels, every `sequenceDiagram` message label at about 1.0:1).
**Recoloring the measured classes was the first fix and it covered only the diagram types the
fixtures carried.** Giving the diagram back its own palette covers every type with no per-class
enumeration. In v13 the SVG paints through `--mermaid-*` custom properties with literal palette
fallbacks, so the diagram still carries its init-time palette into print, and the pre.mermaid token
freeze still governs every stylesheet rule.

**The diagram is a dark object on a white page, so `@media print` treats it as one**: `pre.mermaid`
re-declares the five tokens its own rules resolve through (`--surface`, `--on-surface`, `--code-bg`,
`--purple`, `--muted`) and takes `background: var(--surface)` from the frozen value. Custom
properties inherit, so every `var()` inside the diagram resolves correctly with no class enumeration.

- **Freeze every token any `pre.mermaid` rule reads, or the half you miss goes dark on dark**: a
  first attempt froze only the background, so `packet`'s own overrides still resolved `--on-surface`
  to the paper palette, printing dark text on the new dark ground.
- **`print-color-adjust: exact` is load-bearing**, verified by rendering a PDF with backgrounds
  suppressed (the default): without it, backgrounds drop and light text lands on white paper again.
  Pinned by `palette-check.py` alongside `-webkit-` and all five frozen literals.
- **A light-themed diagram needs none of it**: a trailing
  `@media print and (prefers-color-scheme: light)` block `unset`s all five (falling back to the
  inherited paper palette), sitting after `@media print` on purpose since source order, not
  specificity, is what lets it win.

**Nine more diagram types theme correctly with no code change, verified by rendering each against
both palettes and reading `getComputedStyle` on every colored element, not by reading the exported
SVG's own attributes.** That last part matters: a Mermaid element can carry a literal
`fill="#191970"` attribute and still paint the themed color, because an SVG presentation attribute
sits at the bottom of the cascade and any ordinary CSS rule beats it with no `!important` needed.
Reading the attribute string alone would have misreported every one of these as broken.
`classDiagram`, `stateDiagram-v2`, `erDiagram`, `requirementDiagram`, `kanban` and `radar-beta`
resolve every color through `primaryColor`/`primaryBorderColor`/`primaryTextColor`/`lineColor`, the
same four this template already themes for `flowchart` and `sequenceDiagram`. `gitGraph` and
`treemap-beta` looked suspect at first pass (their commit and section colors are not literal hex
matching `mermaid-palette.json`) until a second render with `primaryColor` swapped to a probe red
moved those same colors in step: both derive their palette from `primaryColor` by hue rotation,
so they track this template's purple correctly, they just do not equal one of the pinned hexes.
All nine carry a fixture in `samples/dark-charts.html` under "More diagram types"
(search `classDiagram`).

**Mermaid's own `timeline` keyword is a twelfth working type, unrelated to this template's
`dl.timeline` component.** Same keyword, two different things: one is a Mermaid diagram, the other
is HTML this stylesheet themes directly. Confirmed themed the same way as the six above. Fixed in
`samples/dark-charts.html` (search `Mermaid's own <code>timeline</code>`), and the name collision
is worth flagging to a generator that greps this file for "timeline" and finds the wrong hit.

**`architecture-beta` needed two new `themeVariables`, confirmed by the same swap
test.** `architecture-beta`'s connecting lines and group boundary rendered at Mermaid's literal
mid-grey; `archEdgeColor` (the same token as `lineColor`) and `archGroupBorderColor` (the same
token as `clusterBorder`) fixed both. Both are real `themeVariables`, mirrored into
`mermaid-palette.json` like every other hex here.

**`gantt` needed no `themeVariable` at all, and the `gridColor` this repo once added for it was
removed as dead.** The axis already paints from this stylesheet: in the fixture, `.grid .tick line`
computes to the themed rule colour and `.grid .tick text` to the foreground, in both schemes, with
no `themeVariable` in front of either. The swap test settles it: writing a probe red into
`gridColor` in both palettes left the gantt render byte for byte identical, md5
`ae55bd6ce30e1c68ed5f7a24e126b1ae` before and after, while the same test on `archEdgeColor` moved
the edge stroke as expected. A `themeVariable` with nothing to paint is a dead declaration, the
same objection that removed a dead `font-family` rule. **`gantt`'s axis was a real
defect, and a chart option rather than a `themeVariable` is what fixed it:** at default tick
spacing Mermaid drew every date twice, thirteen labels for seven days, so `tickInterval 1day` in
the fence is what makes the axis print each date once. **`gantt`'s `today` marker stays Mermaid's
literal red on purpose:** it is a "you are here" signal, not a category, the same reasoning that
keeps the cluster strokes off any accent this template already assigns a meaning
(see the settled decision on `--data-1..4` above). Setting it would cost a new gamut-clipped
hex for a signal that already reads correctly. **The trade: no fixture renders that marker**, since
the sample's axis sits months away from the current date and the marker lands at x=47252 in a
1228-wide viewBox, outside the visible area. The decision is therefore untested rather than wrong,
and a consumer chart that does include today is the first place it will show.
`architecture-beta`'s arrowheads were checked and
found not to exist on this diagram's edges at all (no `<marker>` in the render), so
`archEdgeArrowColor` was left out, on the same dead-declaration objection as `gridColor` above.
Both diagrams carry a fixture in `samples/dark-charts.html` (search `Gantt chart` and
`Architecture diagram`).

**Mermaid 13 surfaces `accTitle`/`accDescr` natively for every diagram type, including `xychart`,
`kanban` and `timeline`.** The fixture writes both keys as front matter, which all three parse
without drawing anything, and every rendered SVG in `samples/` carries a `<title>` and `<desc>`.
**`mermaid.js` still reads both keys off the fence and injects a `<title>`/`<desc>` only when a
render left none**, as a fallback for any type that does not emit them. `script-probe.py` asserts
every `pre.mermaid` svg carries a `<title>`. **Do not move the keys into the fence body**: `kanban`
still draws them as columns.

**`journey` renders empty on roughly one load in five, and no gate in this repo can see it.** The
fence parses, `data-processed` is set, an `<svg>` element exists, and the `<svg>` is empty: the
readiness check every harness here uses (an `svg` with a `.mermaid-zoom` button inside the `pre`)
is satisfied by exactly that state, so `script-probe.py` calls it rendered. Re-running the same
fixture under CDP with a real-time wait rendered it on four loads out of five and left it empty on
the fifth, with no console error on the failing load. Recorded rather than patched: the failure is
inside Mermaid's journey renderer, this template inlines the built bundle and cannot fix it, and a
fixture-level retry would hide a defect a consumer page will also hit.

**`journey`'s task and section fills theme correctly through `fillType0..7`; its actor band and
mood face do not, and are left alone.** The swap test is what told them apart: task and section
color moved with `primaryColor`, the actor band (a fixed seagreen) and the per-task face (a fixed
cornsilk circle with grey eyes and mouth) did not move at all. Both are Mermaid's own literal
colors with no `themeVariable` in front of them, the same defect class as `sankey`/`block`. Left
alone for the same reason `today` was left alone above: a mood face reads as a fixed emotional
scale, not a brand category, and repainting it purple would cost the one piece of information it
carries. Fixed in `samples/dark-charts.html` (search `User journey`).

**`zenuml` now ships inside Mermaid 13's lazy bundle, but has no fixture here.** v12 needed a second
`@mermaid-js/mermaid-zenuml` import; v13 includes `@mermaid-js/diagram-zenuml` as a first-party
plugin in `@mermaid-js/mermaid-max`, loaded lazily. No sample fence exercises it, so the template
makes no rendering claim for it. Do not add a fixture without checking its themed output.

## Connections-map layout

`body.conn-map` has exactly two sections in order: **(1) Links, (2) Graph.** Above 900px Links sits
left and sticky with the graph right; below 900px they stack.

**Markup order is the layout order; the stylesheet does not reorder.** CSS `order` once reversed
them, so the visual leading column was Links while tab/screen-reader order started in the graph.
**That was a silent breaking change for consumers**: a page emitted with the old order renders with
the graph in the narrow sticky column and nothing errors. Supporting both orders behind
`:has(> .links)` was rejected: two layout paths in a file every consumer inlines verbatim.

**The article sets layout only, never width**: it once broke out of the page container to be wider
than the default layout, so a connections map and an ordinary page never shared a left edge.
`pre.mermaid` broke out a second time. **Both breakouts were deleted, not ported.** The container is
`--page-width`; the SVG renders at natural size; there's nothing to escape to.

**The full-width row is `article > *`, not an allow-list**: an allow-list would let a new direct
child (e.g. a generator-added footer) silently join the two-column flex row instead of spanning it.

**The sticky column has a height ceiling** (`max-height: calc(100dvh - 2rem); overflow-y: auto;
overscroll-behavior: contain`): `position: sticky` pins nothing once the element is taller than the
viewport; it silently scrolls with the page instead. **`dvh`, not `vh`**: `vh` is the viewport with a
mobile browser's chrome hidden, so on a phone the ceiling sat taller than the area a reader can see and
the column's own scroll ran on under the toolbar. Chromium reports `dvh` equal to `vh` where no dynamic
chrome exists, so this rests on the unit's definition rather than on a render. **`tabindex="0"` is deliberately not on that
column**: the sideways-scroller rule exists for a `pre`/table/`math` whose overflow holds nothing
focusable; the Links column holds links, and focusing one already scrolls it into view.

### Large maps

The default `flowchart BT` fan-out does not scale past a small map: a 50-node production map measured
`viewBox="0 0 7435 798"`, one rank holding 27 of 50 nodes, a horizontal-scroll wall. **Past roughly
15-20 nodes on one rank, restructure rather than widen:**

**1. Cluster into open subgraphs for visual grouping. Never collapse one a reader must click into.**
`subgraphId@{ view: collapsed }` (Mermaid 11.17) deletes every node inside a cluster from the render,
along with each node's own `click` anchors: disqualified outright for a template that exists to
link out to every item it names. An open subgraph still gives visual structure; it just doesn't
reduce node count (point 4 does that).

**2. Switch a large map to the ELK layout engine.** Mermaid 13 moves ELK out of core into the
optional `@mermaid-js/layout-elk` package, which the pinned `@mermaid-js/mermaid-max` bundle
pre-registers lazily: a `config: { layout: elk }` fence opts in with nothing to load conditionally
or race against `mermaid.initialize()`. **ELK is no longer the default layout in v13**: a diagram
naming no `layout` uses the built-in `layered` engine (see [Init config](#mermaid)).

**ELK trades width for height on an unbalanced fan-out: it does not just shrink the diagram.**
Eighteen leaf nodes into one focus node measured `3063 x 174` under dagre vs. `2671 x 324` under ELK:
about 13% narrower, roughly twice as tall. A map already short and wide will read taller under ELK,
not merely narrower.

**Clusters are overridden in CSS to the sheet's tokens.** v12 ELK ignored
`clusterBkg`/`clusterBorder` and hardcoded Mermaid's stock `#ffffde` fill, `#aaaa33` stroke and
`#333` label text; v13 respects the theme variables, but the override stays because it pins the
cluster ground to `--code-bg`, border to `--rule` and title to `--on-surface` across all palettes
and print. `tufte-dracula.css` carries `pre.mermaid .cluster rect` and
`pre.mermaid .cluster-label .nodeLabel` with `!important` (v13's HTML labels plugin renders the
title as a `.nodeLabel` div inside `.cluster-label`). Verified by rendered pixels in both dark and
forced-light, not by reading the exported SVG's own attributes.

**3. Encode relationship type as line style, once, in a legend, not as a text label on every edge.**
The production map carried 39 edges each labelled `technological`/`conceptual` in its own
`foreignObject`, adding to the width dagre solves for. A `classDef` on two edge classes (solid vs.
`stroke-dasharray`) plus one small unconnected legend subgraph states the distinction once.

**4. Past that node count, split into multiple maps rather than hide any node.** Every node stays
present and clickable on whichever map holds it. The production map's 31 technological vs. 8
conceptual edges read better as two focused maps by relationship type (or by era) than as one map
carrying both past the point either reads clearly. A generator decision, not something the template
enforces, but the recommended default past the threshold above.

## Interaction states

**A transition belongs on the resting rule, and `transform`/`scale` are different properties.** The
`.nav-list li a` press feedback was inert for both reasons: the transition named `scale` while the
rule set `transform`, and it sat inside `:active` where it vanished with the state. Now `scale: 0.96`
in `:active`, transition on the base rule. `.mermaid-zoom` (the sheet's only real `<button>`) takes
the same treatment.

**`[tabindex="0"]:focus-visible` is in the focus rule**: the one stop this sheet doesn't own is the
one consumers are told to add (a focused `pre`/`math`/`.table-scroll` would otherwise fall back to
Chromium's default ring). **No `border-radius` in `:focus-visible`**: it tightened `.filter-box`
corners unevenly at the moment the ring appeared (Chromium already rounds an outline to the
element's own radius). **`.nav-list` radius is `calc(var(--radius-sm) + 0.3rem)`**, not
`var(--radius)`, keeping the outer/inner radii concentric as either changes.

**Every hover rule sits inside `@media (hover: hover)`.** Eight rules didn't, and an unguarded hover
rule doesn't fail to apply on touch: it applies at the wrong time and sticks: the browser sets
`:hover` on tap and leaves it set until the next tap elsewhere (measured with real touch emulation).
**The block's position, immediately before `::selection`, is load-bearing**: a media query adds no
specificity, so placed after `prefers-contrast: more` instead, `.nav-list li a:hover` would tie and
win on source order, stripping that mode's underline from hovered nav links.
**`nu scripts/maintain.nu check` gates this**: it fails on any `:hover` line outside that one block, and the copy button's rule was the case it caught. A rule that pairs `:hover` with another state in one selector still has to move whole.

**`pre.mermaid:hover` gets an instant, untransitioned 1px ring, for a pointer only**: hover is
high-frequency and doesn't want motion. **Do not describe it as the touch affordance**: a hover rule
fires after the tap, so it can never advertise anything in advance on touch. The injected
`.mermaid-zoom` button is the real touch affordance.

**The View Transitions API was considered for the mermaid overlay and passed over**: cross-document
support isn't Baseline yet, and the existing `opacity` transition already covers the need.

**The overlay's way out is a `✕` glyph on `.mermaid-overlay::after`**: click-anywhere and Escape
already dismiss it, so this is a cue on an already-clickable surface, not a new target. `cursor:
zoom-out` alone is invisible on touch. Glyph rather than a word (untranslatable in a file consumers
inline verbatim), same `content: "✕" / ""` alt-text convention as the outbound arrow.

**Every transition in the sheet is `ease-out`**: the default `ease` leaves the first frame
near-invisible then rushes, reading as late.

## Keyboard and assistive technology

**Zoom is a real `<button>` `mermaid.js` injects, not a focusable `pre`.** Two cheaper fixes were
rejected: `tabindex="0"` + `role="button"` on `pre.mermaid` makes the SVG's content presentational,
hiding its `graphics-document` name; `tabindex="0"` with no role leaves a focusable generic, and
`aria-label` can't name `role=generic`. A native button gets keyboard/pointer support and an
accessible name for free, leaves the SVG untouched, and doubles as the touch affordance `cursor:
zoom-in` could never be.

**The observer that creates the button has to be idempotent**: Mermaid rewrites the `pre`'s children
after first render, so a one-shot guard let the second pass delete the button and then blocked
recreation. It now re-adds the button whenever one is missing, and marks the **SVG** (not the `pre`)
for the click listener.

**The overlay is a native `<dialog>`, opened with `showModal()`**, replacing an earlier hand-rolled
`<div>` (`role="dialog"`, `aria-modal`, manual focus, manual `inert` toggling, a guarded document-level
Escape listener). `showModal()` provides all of it natively: implicit role/`aria-modal`, the rest of
the page excluded from focus/a11y tree with no sibling touched, focus moves in automatically, Escape
closes via the browser's own `cancel` event. `aria-label` still needs setting by hand (a `<dialog>`
has no accessible name of its own).

**Close runs through one `hide()`**, called from both a `click` listener on the overlay and a
`cancel` listener that calls `preventDefault()` first, so the same cleanup runs either way (drop the
`active` class, call `overlay.close()`, empty its `innerHTML`). `close()` runs synchronously rather
than deferred to `transitionend`, since a transition that never completes would otherwise leave the
dialog open forever with no cleanup. **The trade: the overlay fades in but does not fade out**: `showModal()`'s top-layer removal is synchronous, and a removed property can't transition. Not
pursued via `@starting-style`/`transition-behavior: allow-discrete`, since a dismissal a reader asked
for isn't a state worth watching happen. **Focus returns to the opening button for free** via
`close()`'s native restore.

**The zoom button is named from the diagram (`accTitle` → SVG `<title>`), not a hardcoded constant**: a page with several diagrams would otherwise get several identically named buttons. `aria-label` is
`label + ': ' + title`; the overlay takes the same name on open. `xychart`, `kanban` and `timeline`
drop the `<title>` Mermaid emits for other types, so `mermaid.js` supplies it from the fence's
`accTitle` before naming the button (see *Mermaid*). Every diagram in the fixtures now carries a name,
and `script-probe.py` asserts it.

**The `pre` region is named for what the container IS, not for the diagram inside it**
(`window.mermaidRegionLabel || 'Scrollable diagram'`): the bare title would repeat what the SVG
already exposes as its own `graphics-document` name, so a screen reader read the diagram title, the
word "region", and the diagram title again. **The trade: several regions on one page now share a
name** where each was once unique: weighed deliberately, since the duplication cost was paid on
every entry into every diagram, while the shared-name cost only hits a reader browsing a region list
below 600px, one step before a uniquely named diagram. **Do not "fix" this by putting the title back
in the label.**

**`pre.mermaid` is a labelled region only at widths where it can actually scroll**, because an unconditional tab stop
would put a stop on every diagram above 600px (measured `scrollWidth == clientWidth` on every fixture
diagram) with nothing to scroll, and it would carry a duplicate-name `aria-label`. Two cheaper alternatives (a second
invented English string; a focusable generic) were declined for the reasons already stated above.
`mermaid.js` matches `window.matchMedia('(max-width: 600px)')` and syncs `tabindex`/`role`/
`aria-label` on `change`: verified by driving a real resize (region absent at 1440px, present at
400px, absent again returning), and swept at 1440/1000/700/601/600/400px confirming no diagram above
the breakpoint both scrolls and lacks a region. **`matchMedia` is now permitted in `mermaid.js`,
`prefers-color-scheme` is not**: the real prohibition was always reading the host's appearance
instead of the cascade. **The breakpoint is pinned in both files** (stylesheet and `mermaid.js`
separately); a move on one side alone is invisible in a render of the other.

`window.mermaidZoomLabel`/`mermaidRegionLabel` override the two label words, following the
`mermaidSecurityLevel` convention (all three are hardcoded English in a file consumers inline
verbatim). **`accTitle`/`accDescr` are consumer obligations**: fence directives no stylesheet change
can supply; without them the SVG is a `graphics-document` with no accessible name.

**The sidenote margin-toggle checkbox is inert by design, and its `display: none` rules must stay**: `.sidenote` is `display: block` at every width, so the Tufte collapse pattern does nothing here, but
consumer generators still emit that markup and dropping the rules would show raw checkboxes on every
page.

**`math[display="block"]` takes `tabindex="0"`, `role="region"`, and a label**: it's a scroll
container like `pre` (own `overflow-x: auto`), and `role="region"` costs nothing here since Chrome
exposes no native `math` role either way. **Pandoc's `span.math.display` takes the same three, and
the consumer supplies them.** CSS cannot add a tab stop. Chrome 132 and Firefox focus a scroller
with no focusable child on their own, and Safari does not. No script adds them either: `mermaid.js`
fails offline and `filter.js` loads only with a filter box.

## Direction, zoom and growth

**Sidenotes float to the inline end, with the physical value first as fallback**: `float: right;
float: inline-end; clear: right; clear: inline-end`: a browser that can't parse `inline-end` drops
that line and keeps LTR behavior. `margin` is `margin-block`/`margin-inline` for the same reason.

**`th`/`td` are `text-align: start`, not `left`** (`.num` uses `end`), or cells stay left-aligned in
RTL while the surrounding prose flips. **`h1`/`h2`/`h3` carry `overflow-wrap: break-word`**: the
only text in the sheet without a break rule, so a long title word ran off the page under text-only
zoom.

**`--gutter` folds safe-area insets at every width, not only under 600px**: a landscape phone is
wider than the mobile breakpoint yet still has lateral insets larger than the desktop gutter, so text
ran under the notch without this. **The `0px` `env()` fallbacks are load-bearing**: without them, a
browser with no support makes the whole custom property invalid at computed-value time, taking the
`width: min(...)` calc down with it. Not verified on real hardware (Chromium doesn't emulate insets).
**The insets need `viewport-fit=cover` in the page's own viewport meta, and no rule here can supply
it**: without that keyword every `env(safe-area-inset-*)` reads `0` on the one class of device that has
them, so the whole feature is inert on the pages that need it and invisible everywhere else. The
fixtures carry it and `CONTRACT.md` § 2 asks a generator for it.

**A container query is the right instrument and a media query cannot substitute**: `em`
inside a container query resolves against the container's own font size (correctly asking "is text
large relative to space"), where a media query's `em` resolves against the browser's initial size and
sees nothing at a doubled root. **The query alone is not the fix**: its threshold decides whether
anything happens at all, and the entry below carries the number. Two things about it are load-bearing:
the `:has()` scoping (plain `container-type: inline-size` on every `section` would also shrink the
conn-map sticky sidebar at zoom), and its position after the `max-width: 600px` block (container
queries add no specificity, so source order decides).

**The threshold is `38em`, and `15em` sat below the width the grid stops fitting.** Measured
2026-10-10 on the consuming corpus's rendered proof-test pages, headless Chromium. At a doubled root
font the three-column grid holds at 1280px and 320px, and overflows on **7 of 7** pages at 600px (492px
past the edge), at 768px (375px) and at 1024px (139px). The widest label measured 30.7em in the
container's own font size, and a 4.9em chip with 1.8em of gutters puts the need at 37.4em, so the
collapse has to fire below that. `15em` only ever matched a 240px container while the failure starts
at 269px. At 320px those pages overflow for a second reason the same threshold covers: the
`max-width: 600px` block sizes the chip's track `1fr`, the track's automatic minimum reads
`.verdict`'s `min-width: 5.2ch` rather than the chip's own width, and a 68px chip in a 34.6px track put
its right edge at 308px against a 305px client width. A scorecard in a container under 38em is one
column whatever the chip inside it does, so one number fixes both. Cost, measured the same day: a
scorecard in a container between 240px and 608px now stacks where it kept two tracks, which is every
viewport below about 640px.

Two earlier attempts failed: `minmax(0, max-content)` tracks let a track shrink to zero without the
`.verdict` chip shrinking with it (chip spilled out); `auto` tracks plus `overflow-wrap: break-word`
fixed only one width, since **`break-word` does not reduce a box's min-content contribution, and
`anywhere` does.** A third pair was measured 2026-10-10 and rejected: a `minmax(min-content,
max-content)` label track with `overflow-wrap: anywhere` on `.sc-label` clears the zoom band but
leaves 3px at 320px, and a `max-content` chip track in the 600px block lets a spanning `.sc-note`
inflate both tracks to 1661px.

**At 400% text-only zoom the page still scrolls sideways**: past what WCAG 1.4.4 asks for, and
nobody chases it further. The threshold above is what keeps the 200% case clean on the pages
measured.

## Cascade layer

**The whole sheet sits in one layer, `@layer tufte-dracula`.** Before it, a consumer override had to
win on specificity against syntax-highlight groups at `0,2,0`. **Unlayered author styles beat every
layered author style for normal declarations, whatever the specificity**: a consumer's plain
`h1 { color: … }` now wins with nothing here needing to move.

**The `!important` declarations became harder to override, not easier: that's the trade.** In the
important half of the cascade the layer order reverses, so every `!important` here beats a consumer's
unlayered `!important`. A consumer who genuinely needs to win declares their own layer ahead of this
one. Lifting those rules outside the layer was rejected (two sit inside a media query, meaning
duplicated `@media` blocks).

They fall in three groups: **six fight Mermaid**, which nothing else can reach (four fight its
id-scoped injected stylesheet: `packet`, `cluster` fill/label; two fight its inline `style`
attributes: conn-map and narrow-viewport svg sizing); **`.filter-hidden { display: none !important }`**
(a consumer override there means a filtered row stays on the page); **the `prefers-reduced-motion`
reset** (has to beat every transition/animation the sheet declares).

**One layer, not four** (`@layer reset, base, components, utilities`): that convention is for a
stylesheet a consumer composes from parts and can reorder; this is one file, inlined verbatim, in a
fixed order.

**Do not re-indent the sheet body.** The wrapper opens on line 3 and closes before `</style>`; a
re-indent rewrites every line, putting `git blame` on the whole stylesheet at one commit, breaking the
trace from a declaration to the change that made it look that way. `scripts/build-sample.nu` also
slices `:root` with a hard-coded `^    ` de-indent.

**`:is()`/`:not()` both take the highest specificity of their arguments**: `:is(ul, ol, menu):not(.nav-list)` scored a class weight from a class it never matches, silently
outranking the nested-list rule below it. The `:where()` form scores zero on both sides. **Check the
specificity of a negation before trusting source order.** The other `:is()` groups stay (the layer
already gives consumers an override, and two would break if lowered: syntax-highlight groups must
beat a loaded highlighter theme, the permalink group must beat the plain `a` rule).

## Appearance modes

**`@media (prefers-contrast: more)` reassigns tokens, not elements**: raises every accent to the
mode's 7:1 floor against `--code-bg` (the harder ground); `--surface-alt` *darkens* there (its job as
row-hover/tinted-root fill is to be unmistakable). `a` takes a thicker `currentColor` underline, and
the focus ring widens. **`.nav-list li a` repeats the underline declaration**: a media query adds no
specificity, so without the repeat the base `.nav-list li a` rule outranked the mode's `a` rule,
leaving every nav link underline-free in the one mode built for the strongest cue. `mark` does not
reach the mode's floor (the `--highlight` alpha wash caps what the composite can reach, and lowering
alpha would defeat the highlight's purpose).

**`@media (prefers-color-scheme: light)` is a full second screen palette, not the print palette**: reusing print fails on screen for three reasons: `--surface`/`--surface-alt` are both pure white
there (killing row hover and the overlay backdrop), `--code-bg` is a paper compromise, and the
accents are tuned against white rather than a light code fill. In light mode `--surface-alt` is
*darker* than `--surface` (row hover reads like dark mode); `.verdict` keeps its filled form (no
print-style outline needed); `--purple-bright` inverts to `calc(l - 0.06)` (brighter is less contrast
on a light ground).

**Mermaid follows the media query by reading a CSS token, never `matchMedia`.** `:root` declares
`--mermaid-scheme: dark`, the light block overrides it. **`matchMedia` reads the host; the token
reads the cascade**: the forced-light preview pages only work because they rewrite the `@media`
condition, which `matchMedia` can't see but a computed custom property resolves correctly. A deleted
token fails silently (`getPropertyValue` on a missing property returns `''`, not `'light'`);
check 6 now asserts all four: `:root` declares `dark`, the light block declares `light`, `mermaid.js`
reads the token by name, and `mermaid.js` does **not** read `matchMedia`.

**The dark-island design (light mode handing `pre.mermaid` the dark palette back as inherited custom
properties) was tried and removed**: it looked fine but was wrong three ways: a dark slab beside a
light sidebar reads as broken; the card-width fix needed a `width: fit-content` that clipped
`quadrantChart` and collapsed self-sizing SVGs; the re-declared palette was a third `:root` projection
needing its own gate. **The net change after deleting it is fewer rules than before it existed.**

**A scheme flip with no reload leaves the diagram stale**: the token is read once, at init; a live
re-theme means a re-init, a re-render from source, and a fresh `MutationObserver` race. **An in-page
toggle was asked for and refused**: the fixtures carry exactly one `<style>` and three payload
`<script>` blocks (four on a dark fixture, which adds the seasonal head snippet), both gated, so a
toggle would need a second theming convention or another inlined script.
Take it only as a deliberate public-API decision if a consumer asks for a manual override as a
feature.

**Four generated preview pages carry the light palette to the web instead**, rewriting the light
condition to `@media all` and the contrast condition to `@media not all` (forcing light alone isn't
enough: it would leave the contrast block's non-token rules live). **The generator raises when the
rewrite no-ops**, or Pages would serve a dark page called light while regeneration still compares
clean. **Do not remove the light-preview banner to tidy it**: the filename no longer carries the
warning, so the `markdown-alert-caution` block, the `CONTRACT.md` § 1 statement, and the pages'
deliberate exclusion from the contract-files list are what's left to carry it. **Nothing outside this
repo should pin a page whose media queries were rewritten.**

**There is no high-contrast preview page**: that mode leaves `--surface` alone, so a forced page
would look almost like the dark sample and teach nothing; CI renders it and attaches the image to the
PR instead.

**Two gates cover the modes, covering different halves, neither a screenshot diff** (layout is
identical across modes, only color moves). `.github/palette-check.py` check 5 re-derives the contrast
floor for every palette on every run, overlaying each mode block's overrides on the default
palette the way the cascade actually resolves it. `.github/render-modes.py` covers that the palette
**arrives**: **headless Chrome cannot be told which media query to match** (`--force-dark-mode` etc.
all leave the OS's own result unchanged), so each render rewrites **every** mode condition in a
scratch copy, the target becoming `@media all` and the rest `@media not all`. **Neutralizing the
other conditions is the load-bearing half**: its absence failed CI on the first attempt (a
dark-appearance mac measured its own light-runner result as correct). The pixel read needs no image
library: for the first pixel of PNG row 0, every filter type predicts from an all-zero left/above
byte, so the filtered byte is the raw byte. Renders are **advisory on purpose**, not in
`REQUIRED_CHECKS`: the assertions are the gate, the images are for a person to look at.

**`light-dark()` was considered for the mode swap and passed over**: each mode redeclares roughly
fifteen tokens in one `:root` block; `light-dark()` sets one declaration at a time from two values,
meaning fifteen inline calls instead of one block to keep in step.

**High contrast and light mode do not compose, and the ordering is deliberate**:
`prefers-contrast: more` is declared *before* the light block, so a reader asking for both gets the
light palette at its own floor rather than a fourth, never-built high-contrast-light palette. **The
failure mode of a wrong order is much worse: dark high-contrast accents on a white surface. Do not
reorder the two blocks.**

### Seasonal palettes

**Each seasonal palette is a pair of `:root[data-season="<season>"]` blocks, and the stylesheet never
sets the attribute.** CSS cannot read a date, so a consumer sets it. The head snippet in `CONTRACT.md`
§ 1 does that from the reader's local calendar: St Patrick from 1 March through 17 March, Chartreuse
from 1 May through 16 May, Independence Day from 28 June through 4 July, Thanksgiving from
1 November through the fourth Thursday of November, and Christmas from the fourth Friday of
November through 28 December, all inclusive. The fourth Thursday is Thanksgiving Day, and the fourth Friday falls on the next day
except in a year where 1 November is a Friday. Rows are checked in order and the first match wins,
so Thanksgiving keeps those days and Christmas starts the day after its end. The rows live in `SEASON_RANGES` in
`scripts/build-sample.nu`, so the fixtures, the preview pair and the display name all follow one edit.

**A date inside an existing range belongs in `SEASON_OVERRIDES`, not in a second range.** Overrides
are emitted before the base rows, so the first-match rule lets them carve one day out of whichever
range holds it: Poland owns May 3, August 15, November 11 and December 6, and two of those days sit
inside Thanksgiving and Christmas. This is a priority rule over the same calendar rows, not an
override API: nothing reads a URL, a query string or a storage key, and the payload still never
reads a date.
**The payload stays four files.** A fifth file would change the contract for every consumer, and
`filter.js` loads only on a page with a filter box, so neither can carry a check that every page
needs.

**Do not put date logic in the CSS, `mermaid.js` or `filter.js`.** **Do not make the snippet a
`type="module"`, `defer` or `async` script, and do not place it after the payload.** `mermaid.js`
reads `--mermaid-scheme` once, when its module evaluates, so a snippet that loses that race draws a
default diagram on a Christmas page. **Do not add a manual override API.** The scheme toggle was
refused for the same reason: a second theming convention for one request. An `SEASON_OVERRIDES`
row is not that API: it is another calendar row with a higher priority, and it still only runs in
the snippet the consumer pastes.

**The season yields to contrast and print by media condition, not by cascade order.** The attribute
selector outranks the contrast and print `:root` blocks on specificity, so the guard is the
condition: `screen` and `prefers-contrast: no-preference`. **Do not remove either half**, and do not
build a seasonal high-contrast palette. It is the same stance as light mode and high contrast not
composing.

**Dark Christmas grounds the page in Phthalo green (`#123524`) and shapes the surfaces around it, and
light Christmas turns them cream.** The accents remap to holly, gold, ice and cranberry, and both
blocks restate every token they change. Both clear the floor of the mode they sit on (4.2:1 and
4.5:1), the data ramp keeps its pinned fractions, and the light accents keep the 55 to 65 percent
band. **Measure `--link` against the sRGB ceiling.** It is not in `P3_WIDENED`, so a chroma sized
against the wider ruler lands at 79 percent and fails check 8. **Keep the light Christmas surface
warm.** It sits more than twice the render tolerance from the plain light surface, so
`render-modes.py` can tell the two apart. Pulling it back toward `#fcfcf8` makes that gate pass for
the wrong palette.

**Dark Thanksgiving turns the surfaces brown, and light Thanksgiving turns them parchment.** The
accents remap to amber, cranberry, plum and olive. The light surface is a warm parchment
(`#feedd8`) so it differs from both the plain light `#fcfcf8` and the light Christmas `#fdf9ea` by
more than twice the render tolerance; three creams inside that tolerance would let `render-modes.py`
pass the wrong palette. The dark surface stays a warm near-black (`#291b0f`), distinct from the
Phthalo green Christmas ground. Both blocks restate every token they change and hold the same floors
and bands.

**St Patrick turns the dark surfaces shamrock and the light ones mint.** The dark surface is a deep
saturated green (`#02331d`) rather than the Phthalo green Christmas ground, and the light surface is
a cool mint (`#d6f7dc`) rather than one of the warm creams or the chartreuse field, so
`render-modes.py` can tell all four apart. The accents remap to gold (`--orange`, `#e4b24d`) and
shamrock (`--purple` and `--green` at two nearby hues), with the usual blue link and rose status
roles. Both blocks restate every token they change and hold the mode's floor, the pinned data
fractions and the light accent band. Gold is an accent, never a ground: light text on a gold fill
would not clear the floor.

**Independence Day turns the dark surfaces navy and the light ones pale blue.** The dark ground
(`#101d38`) is a cooler, bluer near-black than the default slate and the Phthalo green Christmas
ground; the light ground (`#e8f3ff`) is a pale blue, distinct from the warm creams and the two green
fields. Accents
remap to flag blue (`--purple`), flag red (`--pink` and `--red`), a teal `--green` for status, and
gold `--orange` for the caution role. Both blocks hold the mode floor, the pinned data fractions and
the light accent band. Dark `--purple` sits at a lower lightness than the other seasons so its
`--purple-bright` derivation still fits the P3 ceiling at L + 0.07.

**Poland overrides four single days and turns the surfaces flag red and white.** May 3, August 15,
November 11 and December 6 are rows in `SEASON_OVERRIDES`, so they win the first match against
Chartreuse, Thanksgiving or Christmas. Red and white dominate: the dark ground is deep crimson
(`#371111`), the light ground a pale rose (`#fceae8`), and the eagle's gold carries the link and
caution roles. The data ramp is gold, crimson, rose and white-gold, so it stays inside the crest
rather than importing a categorical blue. Both blocks restate every token they change and hold the
mode's floor, the pinned data fractions and the light accent band.

**Bois Jacques turns the dark surfaces frozen slate and the light ones snow shadow.** The window is
December 29 through January 13, the Ardennes winter the 101st Airborne held at the Bois Jacques
forest. The dark ground is a cold near-black (`#11161d`), the light ground a blue-grey snow shadow
(`#dfe7ef`), and the accents are frost blue (`--link`), lantern amber (`--orange`) and a pale
conifer green (`--green`). The data ramp stays inside that weather: ice blue, sky blue, conifer and
a dull gold. Both blocks restate every token they change and hold the mode's floor, the pinned data
fractions and the light accent band.

**The year boundary is two rows of one season, not a wrapping range.** December 29 through 31 and
January 1 through 13 are separate rows with the same `season` value. The snippet compares months
linearly, and January is an ordinary month in the visitor's current year, so a wrap rule would be a
second calendar convention for one boundary. **Do not add wrap arithmetic to the snippet.** The
light surface is deliberately darker than the other light grounds: Independence Day's pale blue
`#e8f3ff` sits inside twice the render tolerance of a lighter snow shade, and `render-modes.py`
would then let the wrong palette pass.

**Chartreuse starts from the swatches and is muted for this palette.** Dark is green chartreuse:
the surface is a shade of Vintage Chartreuse (`#9BA434`, rendered `#4d5208`), `--purple` is the
Yellow-Green swatch (`#9ACD32`, rendered `#b5df76`), and `--green` is Vintage Chartreuse at accent
lightness (`#c9d374`). Light is yellow chartreuse: the surface is `#CDE62E` (rendered `#cce630`),
between Pear `#D1E231` and the `#CAE415` shade, with `--purple` near the `#62673D` shade and
`--orange` from Peridot (`#E6E200`) pulled to text lightness. Chroma is reduced to clear the
contrast floor and the 55 to 65 percent light accent band, so the rendered hex is a muted projection
rather than the raw swatch. Do not paste a swatch hex into a token. **The two grounds are mid-tone
by design**: the light page is the vivid chartreuse field, and the dark page is the olive ground
rather than a near-black, so every accent in both blocks is darkened or lightened to keep its floor.
The dark block also restates `--highlight` at `calc(l - 0.10)` of its orange, because a wash of the
lighter accent behind light text measured below 4.5:1 at the inherited shift.

**Aurora turns the dark surfaces violet polar night and the light ones pale aurora green.** The
window is January 14 through February 28, the stretch between Bois Jacques and St Patrick. The
dark ground is a cold blue-violet rather than the Bois Jacques slate, and the light ground is a
green field rather than a blue-grey, so the two winter seasons read as different weather. Accents
are aurora green, violet, ice blue and solar gold. The data ramp stays inside that light: ice,
violet, aurora green and a dull gold.

**Birthday turns the dark surfaces deep wine and the light ones pale blue.** The window is
August 25 through 27. The dark ground is a wine red rather than a neutral near-black, and the
light ground is a clear blue rather than a warm cream or a pale rose. The light choice is
deliberate: the cream, parchment and rose surfaces already sit close together, and a fourth warm
ground would let `render-modes.py` accept the wrong palette. Accents are candle gold, coral, mint
and sky, so the page reads as celebration without turning the data ramp into confetti.

**Oktoberfest turns the dark surfaces pretzel brown and the light ones wheat.** The window is
September 20 through October 5. The dark ground is warmer and lighter than the Thanksgiving
brown, and the light ground is a stronger wheat than the Thanksgiving parchment, so the two
autumn palettes stay distinguishable. Accents are Bavarian blue, wheat gold, hop green and a
pretzel crust red. The data ramp stays in that festival: blue, wheat, hop and brown.

**Halloween turns the dark surfaces aubergine and the light ones pale lilac.** The window is
October 24 through 31, which keeps it clear of Oktoberfest and leaves October 6 through 23
unseasonal. Accents are pumpkin, bone, witch violet and moss. The dark ground is a purple-black
rather than the Thanksgiving brown, and the light ground is a lavender rather than the warm
creams, so the two late-autumn windows do not share a surface. The data ramp is violet, pumpkin,
moss and bone gold.

**The spring palettes use distinct grounds.** Spring Thaw pairs wet umber and oat paper with
meltwater blue and copper. April Rain pairs storm navy and cloud blue with periwinkle and steel
blue. Dogwood pairs olive charcoal and ivory with petal pink and muted violet. Keep the grounds
far enough from the neighboring palettes for the render gate to detect a wrong selection. Do not
reuse the Independence Day navy or the Christmas cream.

**`--mermaid-scheme` takes `dark`, `light`, and a pair of names for each season.** Each value
selects one hex map in `mermaid.js`. There is no seasonal `classDef` set: the ban on a `classDef`
hex line for a page that follows appearance covers a page that follows the date too.

**Three kinds of page carry a season.** The dark fixtures carry the snippet, so each turns seasonal
inside a window. The four light previews never show one. The forced season previews set the attribute
in markup and rewrite the season conditions to `@media screen`, so the date and the contrast setting
stop mattering and print keeps its own palette. `.github/season-probe.py` runs the verbatim snippet
against a mocked clock at every window edge in three time zones, and it must keep doing so: a bound
off by one day would otherwise show a season a day early.

**A date-range palette is one `SEASONS` row in `.github/palette-check.py` and one `SEASON_RANGES`
row in `scripts/build-sample.nu`, plus the checklist in `CONTRACT.md` "Adding a New Date-Range
Palette".** The mode names are a convention, not per-season data: the attribute value is the season
name, `--mermaid-scheme` takes `<season>` and `light-<season>`, and Mermaid's sections are
`init<Name>` and `init<Name>Light`. Every merge, dump key, floor, P3 membership and accent band in
the drift gate derives from the row, `scripts/maintain.nu` derives the Mermaid section list from
`palette-check.py --dump`, and `mermaid.js` tests lightness with `startsWith('light-')` so a light
season needs no script edit. **Do not write a season special case outside the two rows.** A second
hardcoded list is the drift the registry exists to remove, and a name that breaks the convention
splits `--mermaid-scheme` into a string table again.

## Print

**The print block overrides palette tokens, not elements**: `background`/`color` on `body` alone
would leave every accent at its dark value on white, breaking both print paths (near-black text on
dark fills with backgrounds on; light text stranded on white with them off, Chrome's default).

**Accent lightness is chosen against the print `--code-bg` gray, not white** (the harder ground).
`--surface-alt` goes pure white too (only the overlay backdrop, never simultaneously on screen and
paper).

**`.table-scroll` releases its cap on paper** (`max-height: none; overflow: visible`): a scrollport
is a screen affordance; on paper it's a guillotine with no mark that content is missing. The existing
`tr { break-inside: avoid }` and `thead { display: table-header-group }` carry the released table
across pages. The fixture's wrapped table is twenty-four rows, not three, to actually exercise this.

**Page breaks**: `p` takes `orphans: 2; widows: 2`; headings take `break-after: avoid`;
`break-inside: avoid` covers `tr`, `blockquote`, `aside`, `details`, `.scorecard`, `.verdict`, `img`,
`.markdown-alert`, `pre`, `dl.timeline > dd`, `math[display="block"]`; `thead` takes
`display: table-header-group`.

**`pre` belongs in that `break-inside: avoid` list**: the worry that it would be "ignored or
overflow" on a block longer than a page was wrong: a fence that fits moves whole to the next page
with its heading; one that can't fit splits with nothing lost, reprinting its fill and accent bar on
every fragment. **That's the standard resolution, and it's the behavior you want.**

**`.verdict` prints as an outlined label**, moving its semantic color to `color` (its fill carried
the meaning, invisible with backgrounds off). `.badge` needs no print rule: already an outlined
`--label` chip, and print reassigns `--label` for it automatically.

## Filter

`filter.js` is the third inlined payload. Three load-bearing decisions:

- **The scope is the sibling span, not the parent.** From the input, walk forward over siblings,
  stopping at the next `input.filter-box` or the end; within that span filter `tbody tr` and
  `.nav-list > li`. **No `closest()`, no id-matching**: the script never needs a consumer's ids, and
  a stop at the next filter box is predictable with no read of the source.
- **The script creates the empty line rather than requiring it**, starting `hidden` (`.filter-empty`
  has no `display` of its own). **It names no query on purpose**: an interpolated string would put
  untranslatable template text in a payload consumers inline verbatim.
- **No CDN, no build step, no comments.** The whole handler is `querySelectorAll` plus
  `classList.toggle`.

**The one-table scope was reversed from an earlier one-input-one-table-one-listener rule, and the
reversal is deliberate**: the fixture's own filter box was inert for six releases under the old rule,
and the largest generator of these pages hand-maintained its own 41-line replacement rather than
inherit a fix scoped too narrow to reach its markup. **A shipped contract file with no reachable user
is worse than no file.**

The script captures `details.nav-group` open state (and `summary .count`) once at bind time and
restores both when the query clears: a group the script opened during a search must not read as one
the reader opened, and **the authored count, not a recomputed `rows.length`, is what's restored**
(the number a generator wrote is a claim about the group, not necessarily a row count; restoring the
authored text avoids the page stating two different, disagreeing numbers).

**The `[role="status"]` line takes a register**: `.filter-box ~ [role="status"]` styles it at body
weight on `--on-surface`, matching every other filter-chrome piece. **The selector stays a sibling
combinator on purpose**: `filter.js` finds the element via `input.parentElement.querySelector`,
wider than any CSS selector could be without claiming every `[role="status"]` on a consumer's page;
the narrower CSS rule styles only the shape `CONTRACT.md` § 6 documents.

`.filter-box` is `font-size: 1em`. **Do not write a `pt` floor here**: 16pt is not 16px, and the
iOS-zoom threshold is 12pt.

**The filter box is a search field in the keyboard's terms too, not only in its `type`.** The fixture
carries `autocomplete="off"`, `autocapitalize="off"`, `spellcheck="false"` and
`enterkeyhint="search"`. Without them a phone keyboard capitalizes the first letter of a query,
underline-checks a term that already matches an entry, and shows a return key where a search key
belongs. **Do not drop them as redundant with `type="search"`**: the type alone does not turn off
autocapitalization or spell-check on every soft keyboard, and `enterkeyhint` is what labels the
action key.

## Nav link separators

`nav > a + a` takes a `border-inline-start` plus symmetric padding: without it, sibling `<a>`
children in a `<nav>` render as an undifferentiated run of link text.

**The wrapped-line separator is a known artefact, accepted.** A link beginning a wrapped line carries
a separator with nothing to its left. **No pure-CSS rule can suppress a border at a line break** (the
wrap position isn't addressable from a selector, and flex wrapping just moves the problem). The
alternatives (a dangling pseudo-element glyph, or no separators at all) were both worse. The fixture
carries enough links to wrap at a phone width so the artefact stays visible.

**The current page takes the accent bar on the same edge.** `nav a[aria-current="page"]` moves the
link to `--on-surface` at weight 600 and writes a `3px` `--orange` `border-inline-start` where
`nav > a + a` would have drawn a `1px` hairline. An attribute selector outranks that rule's three
type selectors, so on the current link the two borders replace each other rather than stacking, and
`0.7em` of padding matches what the separator would have given it. Weight is what survives
`forced-colors`, where the bar and the colour both collapse to one system colour: **do not drop the
weight and keep the colour alone**, or the marker disappears on the one class of device that
overrides it, which is how the same mode caught `nav.toc` once before. An underline was never an
option as the distinguishing cue, since `a` already carries one at rest.

## The index shell

**The shell is scoped to the index, not to the page.** `.index-shell` lays its children out as a grid
above `900px` and leaves block flow alone below it. `body.conn-map` puts the whole `article` into two
columns because a connection page has no running prose to protect; an index page does, so the shell
wraps the section map and the entries and nothing else. **Do not widen the grid to the body**: a
two-column body would narrow whatever prose a consumer puts beside the rail, which is the one thing
the measure rule in [Width and measure](#width-and-measure) forbids, and it would put a second
page-level layout in the sheet to keep in step with `--page-width`.

**Every number is the connections-map rail's**: `clamp(220px, 22vw, 300px)`, a `2.5rem` column gap,
`1rem` from the viewport top, `calc(100dvh - 2rem)`, `overflow-y: auto`, `overscroll-behavior:
contain` and a `--rule-light` edge. Two rails that behave differently for no reason a reader can see
is worse than one rail whose numbers are slightly wrong for one of its two homes.

**`align-self: start` is load bearing.** A grid item stretches to its row by default, and a stretched
item has no room to stick: the rail would scroll away with the entries, and a screenshot taken at
the top of the page would look exactly the same either way. The rail takes its own scroll rather
than growing, so a section map taller than the viewport keeps every entry reachable.

**A filter box cannot live in the rail.** `filter.js` builds its scope by walking forward from the
input over its **siblings**, stopping at the next filter box, and returns without binding when that
walk finds no rows. A box placed in the rail sees only the rest of the rail and goes inert in
silence, which is the defect [The one check that runs the payload](#the-one-check-that-runs-the-payload)
exists to catch. **Do not move a filter box into the rail, and do not widen the scope walk to reach
across the grid**: that walk is the behaviour `script-probe.py` mutation-tested, and a scope that
crosses a layout boundary is a scope no reader can predict. The rail carries the section map, and
the filter box stays a sibling of the entries it filters in the second column.

## Version stamps are not version history

**`scripts/maintain.nu bump` rewrites three anchored stamps and nothing else**: the stylesheet header
comment, the `(template vX.Y.Z, oklch palette)` cell, the `is **vX.Y.Z**` line. A blanket
find-and-replace across `README.md` once walked historical claims forward too, crediting the wrong
release on every bump for prose like "raw HTML is covered as of vX.Y.Z". **Each pattern must match,
or the bump fails**: a loud failure beats a silent no-op that leaves the tree claiming the previous
version while the release process believes it stamped. `CONTRACT.md`'s per-version delta table is the
same shape of risk; a blanket replace would rewrite every row of it.

## Unclaimed elements

**An element the sheet doesn't claim renders in whatever the UA decided**, usually a light-mode
default that survives a dark theme (`mark` came out pure yellow on pure black, `caption` centered
itself, `figcaption` read as an ordinary paragraph, `figure` had no margins at all since the `*`
reset ate the UA's).

**`mark` is a wash, not a chip**: `--highlight` is `--orange` at a tuned alpha, and body copy on it
still clears the text floor with headroom (a higher alpha would read as a chip and cost contrast).
`mark` pins `color: var(--on-surface)` rather than inheriting, since it renders inside `--label`
containers where every other tier fails on the wash. Print inverts it to an outline, the same move as
`.verdict`.

**`kbd` is a ringed chip, deliberately not `code`**: same fill and mono face, but `--on-surface`
text (not `--green`) and a `--rule` ring (not `--rule-light`, since it sits on `--code-bg`). A second
shadow layer (`0 1px 0 var(--rule)` outside the ring, borrowed from factory.strongdm.ai's keycap)
reads as a raised edge. Joins the forced-colors border list (an inset shadow is its only boundary).

**A `caption` sits above the table's frame, not inside it**: `table:has(caption)` drops the top rule,
or the table's own top rule paints above the caption and it reads as a stray first row.
**`figcaption` sets `text-align: start` explicitly**: `pre.mermaid` is centered, and an inheriting
caption would float mid-column.

**A caption takes a second tier for a source or credit line.** `figure`/`figcaption` were claimed as
one register, so a caption naming what it shows and then where it came from ran together as two
sentences of the same weight. `.byline` inside `:is(figcaption, caption)` becomes a block: the
annotation tier the sheet already has, italic and muted, one line under the caption it belongs to.
No new class and no new token, since the hue budget is spent and the tier exists. **Its
`font-size: 1em` is load-bearing, not cosmetic**: `.byline` and a caption both carry `1rem`, so
without the reset the source line compounds to a size below the five-step scale, the trap this file
records under Type scale. Nested inside a `caption` it also loses the italic that distinguishes it there, since
`caption` is already italic, and colour alone carries the tier.

## Markdown coverage

The sheet was written for hand-authored markup; a consumer can also point a markdown converter at it.
Every construct a converter emits lands in a theme register with **no classes of its own**. **Do not
invent classes for markdown constructs.**

**`h4`-`h6` all sit at `1em`**; weight (600/500/500) and color (`--label` then `--muted`, h6 also
italic) carry the tier, since the `*` reset ate UA margins while the UA font-size ramp survived
(a sixth-level heading would otherwise render smaller and heavier than body copy, the exact inverse
of the type scale). **Weight 450 was rejected for h5/h6**: it ties body copy and pushes the same
problem one tier down.

**A presentational attribute loses to author CSS**: `td { text-align: start }` silently beat
`<td align="right">`, so three `[align]` rules fix pipe-table alignment (inline
`style="text-align:…"`, which pandoc emits, already won on its own).

**GFM alerts take the `aside` rule rather than a second callout form**: an alert *is* an aside. The
hue lands on the bar and `.markdown-alert-title`, never body text; `warning` keeps plain `aside`
orange so alert-free and alert-heavy documents read the same. GitHub's octicon is `fill: currentColor`
and takes the hue for free.

**Highlighted code reuses the Rider slot map rather than invents one**: keywords `--pink`, strings
`--green`, numbers/parameters `--orange`, comments `--muted` italic, functions `--link`, types
`--purple-bright`, fields/attributes `--label`, errors/deletions `--red`, punctuation inherits. One
grouped selector per role covers `highlight.js`, pandoc/skylighting, Prism, Pygments, **all scoped
under `:is(pre, code)`** since the pandoc/Pygments classes are one and two letters that would
otherwise repaint a consumer's own markup. **One known, accepted collision**: `.ch` is pandoc's
`Char` in the string group and Pygments' `Comment.Hashbang`, so a shebang renders in the string tier: cheaper than a second selector set.

**Types take `--purple-bright`, and print inverts the lift back to plain `--purple`**: plain
`--purple` is the one ratio the contrast budget records as a failure on `--code-bg` ("nothing puts
purple text on the gray"), but a syntax slot map does exactly that; `--purple-bright` is the same
`oklch(from var(--purple) calc(l + 0.07) c h)` lift `scripts/create-themes.nu` already calls
`bright`, needing no new hex. Print redeclares plain `--purple` since more lightness is less contrast
on light ground.

**Monospace was inheriting italic from `blockquote`/`th`/`summary`**: one rule resets `code`, `pre`,
`kbd`, `samp` inside those three (and `h2`/`h6` for the same reason).

**`color-scheme: dark` on `:root` is not cosmetic**: without it a UA form control renders light-mode
inside a dark page. Print sets `color-scheme: light`.

**The task-list checkbox stays native and gray when checked**: GFM emits it `disabled`, and Chromium
ignores `accent-color` on a disabled control; a repaint would mean a literal hex data-URI SVG with
nothing to gate its drift and unreliable pseudo-elements in Safari. **A read-only checkbox that reads
as read-only is the cheaper answer.** `list-style` drops through
`li:has(input[type="checkbox"]:first-child)` rather than GFM's own class, so it holds for
`markdown-it` output too.

**Five smaller claims**: `del`/`s` drop to `--muted` (full body color would read as emphasis); `samp`
takes `--mono-font`; `sub`/`sup` take `line-height: 0` (a footnote ref shouldn't open its line);
`abbr[title]` gets a dotted rule and `cursor: help`; `img.emoji` loses the `--ring` outline (that's
for figures) and takes `1.1em`.

**Footnotes land in `:is(.footnotes, .footnote)` behind a hairline at the caption tier**, matching
`cmark-gfm`, pandoc, and Python-Markdown's shapes, dropping the duplicate leading `<hr>`. The Tufte
`.sidenote` apparatus is separate and still needs hand-authored markup.

**`.footnote-backref` needs an `aria-label`**: the one accessible-name requirement this repo asks of
converter output, not just hand-authored markup, since `cmark-gfm`/pandoc emit it as a bare `&#8617;`
glyph a screen reader can't name. This is the opposite fix from the outbound-arrow (which was
silenced because it's decorative): a backref is a real functional control, so it gets a name rather
than losing one. `CONTRACT.md` § 2 states it as a generator obligation, numbered per footnote.

**The sheet styles math where it arrives as real HTML; it renders none.** An unstyled
`<math display="block">` overflows the page (same failure as a wide table, same two-rule fix: its own
scroll axis plus `pre`'s margin rhythm). `.math.display` covers both the pandoc `--mathml` span and a
KaTeX box. **A font-size bump was built and dropped**: the math font's x-height already matches the
body serif, and a bump would re-scale math inside `h3`/`td` too.

**TeX is not rendered**: KaTeX/MathJax would be a second hard-offline dependency (Mermaid's kind)
for a construct that may never appear; the sheet styles the containers so a consumer adding KaTeX
gets block layout free.

**Runtime highlighting is `highlight.js`, opted into by `pre > code.language-NAME`, and it degrades to plain
code offline.** The slot map above already styled the emitter classes, so the one missing piece was
something to emit them. `highlight.js` is the third inlined script, behind a pinned
`@highlightjs/cdn-assets` ESM import of the common bundle. **Its selector is the markup every converter
already writes** (`language-NAME` on a `code` inside a `pre`), so this adds no class of our own, which
keeps the rule above. **Never auto-detect**: a block with no `language-` class stays plain, since a
guessed language paints a wrong register with confidence. **`:not(.hljs)` skips server-highlighted
output**, so Pygments, skylighting and a prior `highlight.js` pass are never re-run. **No `highlight.js`
theme CSS loads**: the sheet's selectors are the theme, and a second theme would fight them. Unlike
Mermaid, a CDN failure leaves a readable block, so this is not a hard-offline dependency.

**Every `pre` except `pre.mermaid` gets a copy button, built in `highlight.js`.** It rides the existing script because a
fourth inlined script costs a new fixture check and a new contract line. The button is a sticky `float: inline-end` first
child of the `pre`, so it stays at the visible edge while the block scrolls sideways, and it copies `pre.textContent`, which
covers converters that emit no `code` child. The icon is an inline SVG (`currentColor`) swapped to a check for 1.5s. Nothing is
added when `navigator.clipboard` is missing. **No wrapper element around `pre`**: it would move the margin rhythm and the
`pre > code` selectors. The button is 2.75rem square, meeting the 44 by 44 usability target. `script-probe.py` asserts it and the Mermaid zoom button from the rendered rectangle, so a future size edit that drops below 44 fails rather than shipping quietly.

**Chroma was declined on a namespace argument that turned out to silently exclude Pygments.** Hugo
defaults `noClasses = true` (inline color, mostly moot), but Pygments emits classes by default and is
the highlighter behind Sphinx, MkDocs, Quarto, `nbconvert`. Chroma copies Pygments' class names, so
the same selectors already cover consumers who turn `noClasses` off.

## Raw HTML and other generators

Every converter passes raw HTML through untouched.

**Intrinsic-width media pushes the document sideways, and `img` was the only element claimed.**
`:is(svg, video, canvas, iframe, object, embed) { max-width: 100% }` fixes the same 1.4.10 failure
the MathML block had. **No `height: auto` on that rule, deliberately**: an SVG with a viewBox
preserves its own ratio, and adding it would put a second sizing input on `pre.mermaid svg`, where
three earlier attempts were correct on paper and wrong on screen. **`svg` is in that selector only
because a fixture diff proved it inert against mermaid**: `pre.mermaid svg` already carries its own
`max-width` at higher specificity in every band that matters.

**`body` takes `overflow-wrap: break-word`, not a list of nine selectors**: one declaration inherits
to every prose container, including ones a hand list would forget, at no layout cost (`break-word`
doesn't reduce min-content contribution).

**`position: sticky` is scoped to `thead th`**: unscoped, a `tfoot` header cell would pin to the top
too (a totals row stuck in the header's place).

**The heading permalink stays visible as a chain-link icon, while the section anchor reveals on
hover or focus.** `a.headerlink` carries an inline SVG at `0.8125rem`, stroke `currentColor`,
`aria-hidden` on the icon and its `aria-label` on the anchor, so it reads as a link on touch and at
rest. **Do not restore the pilcrow or set the headerlink back to `opacity: 0`.** The section anchor
(`a.anchor`, a hash) still reveals on hover and `:focus-visible`, and that focus half is not
optional: without it the link stays in tab order while invisible, a keyboard stop nobody can see.

**Form controls take `font: inherit` and a `1rem` floor, nothing else**: `.filter-box` was the only
control that set a family; every other one fell to a small sans-serif below the iOS Safari zoom
threshold. **Appearance is deliberately not styled**: a focus ring, hover, disabled and pressed state
is a button design this document theme (one control) doesn't need. `color-scheme: dark` already
themes the UA widgets dark.

**Three conventions stay unclaimed, reasons worth keeping**: non-GFM callouts (`.admonition`,
`.callout-*`, `.admonitionblock`) render bare: Asciidoctor's is worse, rendering as a `<table>` that
inherits the sheet's sticky header; against three more names for a role the sheet already paints
twice, revisit only when a consumer actually runs Sphinx/MkDocs. Jupyter ANSI output: sixteen names
onto seven accents is a set of choices, not a translation, and the intense variants have nowhere
sensible to land (the `.dataframe` table pandas emits already inherits table rules). `address` and
`.tabbed-set`: `address` keeps UA italic (arguably right for a postal block); `.tabbed-set` shows
every panel at once, and a fix means a claim on a radio-driven widget rather than one rule.

**A solid underline means a link; a dotted underline means an annotation.** `ins`/`u` took the UA
underline at body color (the one mark this theme uses for a link), so track-changes markup read as
clickable. Both now use the dotted form `abbr[title]` already uses.

**`menu` joins all three list rules** (takes `list-item` children): without the indent rule the `*`
reset left its markers hanging outside the box.

**A class family with no consumer stays.** `col-2` and `badge` are the only families here with no
document in the corpus that consumes this sheet, and a zero measures the generator as much as the
stylesheet: a generator that never offers a component guarantees no document uses it.
**`sidenote`/`marginnote` are the Tufte signature and the reason the layout reserves a right margin
at all.** The other families that once sat at zero found users as `CONTRACT.md` and the corpus filled
in, so re-measure before cutting anything on the grounds that nothing uses it.

**`.verdict`/`.scorecard` had the same generator gap, undocumented rather than merely unused**: a
real proof-test page rendered every verdict as bare text, since `CONTRACT.md` had never listed the
markup for a generator to discover. Fixed by adding it (`CONTRACT.md` § 2).

**`.verdict` was missing `display: inline-block`, and `min-width` had been silently dead outside
`.scorecard`'s grid the whole time**: a grid item's computed `display` blockifies regardless of the
rule's own declaration, so `min-width: 5.2ch` only ever held inside `.scorecard`; `min-width` doesn't
apply to a non-replaced inline box at all, per spec, so the same class on a bare `<span>` elsewhere
had no floor under it. No fixture ever put `.verdict` outside `.scorecard`, so nothing caught it; a
short word like `N/A` happened to clear the floor on its own padding, producing an inconsistent
badge rather than a visibly broken one.

## Fixtures are coverage

**A fixture demonstrates states. It does not simulate them.** Several details that look like filler
are regression checks. **A cut to any of these retires the check it exists to be.**

**A fixture is also the copy consumers paste, so its own strings have to be right.** Four weren't:
`.filter-empty` must not state a count (the fixture once said "Clear the filter to see all 4", wrong
for any other list length, and `filter.js` only writes its own copy when the element is absent: so
whatever's in the fixture is what ships and gets copied); `.verdict` text is written in sentence case
(the class already carries `text-transform: uppercase`, so `PASS`/`SEE BELOW` baked presentation into
copy); the `.recent-group` link label reads `View all 12`, sentence case like every other label on the
page, and was `view all` until v1.51.0. Its accessible name carries the same sentence case
(`aria-label="View all 12: Category A"`), because the name is read wherever the visible text is not.
**Do not lowercase it back**, and do not capitalize any other label to match a heading either: a
control label is a sentence, not a title. See Italics for the fourth, the `placeholder` that stated an
instruction where an example belonged.

**A new page means six hardcoded fixture lists, not one**: the page list in
`scripts/build-sample.nu`; the presence, style-and-script-count, and light-preview lists in
`scripts/maintain.nu`; the staleness list there plus `FIXTURES` in `.github/render-modes.py`. **Miss
the `render-modes.py` one and the new page renders in no appearance mode while `check` still prints
`Contract OK`**: that list drives the image count rather than deriving from the directory (the
four dark fixtures times three modes is twelve images, the tell).

Specific fixture details and what they catch: `samples/dark-timeline.html`'s length is the point (four
era groups exercise `--timeline-date`'s multi-list case; citation density is where floated sidenotes
fail; the enlarged marker hit area and `:target` outline were measured against it). The sequence
diagram and quadrant chart sit beside the flowchart because a flowchart shows neither
label-measurement bug (its labels are browser-measured `foreignObject` HTML). `samples/dark-charts.html` carries both bar tables (no other coverage exists for `table.bar-chart`, and its background-image
band is exactly what print/forced-colors take away), the sparkline, the small multiples and the line chart, so the guidance on which form to reach for is checkable by eye. The conn-map focus node's long label is the only place
a mis-sized node box lands in a *constrained* column. The filter's `role="status"` and
`.filter-empty` lines are the only reference copy for both: **nothing hand-written into a fixture
may restate a runtime value the reader controls** (a count can be checked against the page; a quoted
query cannot). The wide `.table-scroll` table is the only instance of that wrapper (eight columns,
twenty-four rows, deliberately past both the sideways-scroll and `70vh` thresholds). The highlighted
code block carries real `highlight.js` emitter classes (the only check the Rider slot map still
matches, and the only place `--purple-bright` renders); the Pygments block beside it is the only
check on the one/two-letter half of the slot map. The MathML block proves `math[display="block"]` is
claimed at all, and the pandoc span after it does the same for `.math.display`. The two permalinks
(`a.headerlink` on an `h2`, `a.anchor` on an `h3`) and the emoji image are the only instances of
their rules.

### Never cite a line number into a generated file

`CONTRACT.md` § 2 once pointed a consumer's generator at fixture line numbers, and **all 22 were
wrong**: a fixture regenerates on every payload edit, so a line number
rots on a change unrelated to the requirement it names, and nothing could see it happen. Renumbering
was rejected (resets the same clock, needs a machine-readable token to gate at all, which is the
whole cost of the real fix). **Each pointer is now a search string** instead:
``(in `samples/dark.html`, search `class="tag-dot"`)``, parsed and verified by
`nu scripts/maintain.nu check`, which refuses to pass on fewer than 20 pointers so a bulk delete can't
make the gate vacuous.

**§ 2 also made two countable claims about itself that had gone false**: that every requirement
points at a fixture or says it has none (five bullets did neither), and its own bullet count stated
in prose (it read "Sixteen" against 21 bullets, with `README.md` carrying its own stale
copy). Both are now derived from the bullets rather than trusted. **A prose claim about a countable
property is a gate waiting to be written.**

**Both the pointer gate and the fixture table-tab-stop scan were local-only for a while, which
doesn't hold a merge.** Both are now one function, `contract-markup-ok`, called from `check` and from
a `main contract-markup` CI subcommand.

**The fixture breaks exactly one § 2 requirement on purpose, and that had to be said out loud**: `samples/dark.html` carries two deliberately overlong `quadrantChart` point labels that § 2 otherwise
bans, since `CONTRACT.md` tells a generator the fixture wins any disagreement. The exception is now
named in both the intro and the bullet.

### A pointer at a heading is a pointer

**A `](#some-heading)` link rots on the same clock as a line number, one edit earlier.** The heading
set moves on every prose edit, and `backlog.md` pointed at `NOTES.md#the-backlog-this-closed` for
every release after a NOTES rewrite removed that section, reading as a working link throughout.
`markdown-links-ok` derives every heading id from the file and resolves every link against it, with
the same floor rule as the pointer gate.

**The headings are read, never stored.** A list of valid anchors is a second copy of NOTES.md and
would go stale the same way the link did. **Do not add one, and do not exempt a file from the scan**:
`themes/rider/README.md` reaches `NOTES.md` through `../../`, which is why the target is resolved
against the linking file's own directory rather than the repo root.

### The one check that runs the payload

`.github/script-probe.py` loads `samples/dark.html` in headless Chrome, drives all three inlined
scripts, and asserts what a reader would see: thirty-two binding assertions over `filter.js`
scope/counts/group-state, `mermaid.js` rendering/zoom-binding/conditional-region, `highlight.js`
runtime and copy button, and the accessibility markup; seven over the forced-colors block; and five
over the chart-fidelity pair. Everything else in CI counts blocks, compares bytes, or measures
colors: **none of that asks "does this handler attach to anything."** Two real defects proved the
gap: the fixture shipped an inert `input.filter-box` for six releases, and a diagram click opened
nothing for several more (see [Zoom](#mermaid)).

**It needs no new dependency**: reuses `render-modes.py`'s same headless Chrome binary with
`--dump-dom` instead of `--screenshot`, a driver script appended to a scratch copy writing results
into the DOM for a one-regex readback (this sat in `backlog.md` for releases on a stated Node/jsdom
cost that was never actually required). **The mermaid half is network-dependent and says so out
loud**: the pinned CDN is probed for reachability first and reported as a `SKIP`, never folded into
a pass. **It refuses to pass on fewer than 20 binding assertions, 7 forced-colors ones and 5
fidelity ones** (3 when the CDN is unreachable), and the binding and forced-colors halves were
mutation-tested (moving `filter.js`'s scope walk up one level, and making the mermaid region
unconditional, each turned the gate red on the exact assertion naming them).

## Repo layout

**The Nushell scripts live in `scripts/`, Python helpers stay in `.github/`: split by who invokes a
file, not by language.** Each Python helper is a CI step appearing verbatim in `contract-check.yml`
and lives beside it; the Nushell scripts are commands a person types.

**Both kinds resolve every path from the repo root, never `cwd`.** Nushell needs two constants,
since `path self | path dirname | path dirname` is not a legal const chain:

```nu
const SCRIPTS = path self | path dirname
const ROOT = $SCRIPTS | path dirname
```

**One instruction file: `AGENTS.md`, read directly by every harness.** The rules once lived in
`CLAUDE.md`, which made a filename a dependency (another harness reading `AGENTS.md` would have
found nothing). The split that replaced it, with `AGENTS.md` for the rules and `CLAUDE.md` for the
Claude Code entry points, then failed the other way: Claude Code's default `claude-md-or-agents-md`
setting loads a `CLAUDE.md` and **skips `AGENTS.md` altogether**, so a session read the short
pointer and never opened the contract it pointed at, with every check still green. Claude Code reads
`AGENTS.md` on its own from v2.1.277 on, so the pointer is deleted and its only content (the two
skills in `.claude/skills/`, and the rules binding a skill) moved into `AGENTS.md`, *Harness entry
points*. **A second instruction file beside `AGENTS.md` is a regression, not a fallback**: it
suppresses the contract instead of accompanying it, so do not add one, leave a stale one or symlink
one. **A skill may only wrap a flow `AGENTS.md` already states in full**: that's what keeps a
harness without skills at full capability, losing an entry point, never a rule. **Do not let a rule
come to rest only inside a skill**, and don't put repo policy in `.claude/settings.json` (status
line config only). `AGENTS.md` sits in the presence gate (`scripts/maintain.nu` and
`contract-check.yml`): a deleted instruction file is the one deletion that leaves every check green
while removing the reason the checks exist.

**Python stays in the three `.github/` helpers, measured rather than argued.** Bash is not a real
alternative (no floating-point arithmetic; the Oklab matrix needs `cos`/`sin`/fractional powers, so a
bash version would really be an awk program in a shell wrapper, trading Python for a less readable
language). Nushell would genuinely drop a language for `palette-check.py` (the math ports exactly),
but it's two hundred lines of the most load-bearing check in the repo, rewritten only to save an
already-preinstalled dependency: **take it if the check needs a substantial change for its own
reasons, not on its own.** `render-modes.py` cannot move at all: reading one PNG pixel needs zlib
inflate, which neither Nushell nor bash has, and the gzip-header inflate workaround always fails its
trailer (a zlib adler32 isn't a gzip crc32), forcing the check to ignore its own exit status: exactly
the quiet wrongness the gate exists to catch.

## Odds and ends

**A shadow-drawn rule on a zero-height box paints nothing.** `hr` read `border: none; box-shadow: …`,
and `border: none` collapses the element to zero height, making the separator invisible at every
width, in print, and in forced colors. Now a `border-block-start`. **Shadow-drawn rules are fine.
Shadow-drawn rules on a zero-height box are not.**

**A pipe-separated `nav` is a flex row, and the rule goes on the link, not between the links**: `nav:has(> a)` takes `display: flex; flex-wrap: wrap`, `nav > a + a` carries the border. As plain
inline anchors, a long destination name broke *inside* the link across lines, splitting labels with
no separator between the halves; a flex item wraps as a unit and carries its leading rule with it.
**The `:has(> a)` scoping is deliberate**: a bare `nav { display: flex }` would also catch a
consumer's `nav > ul`, silently turning it into a shrinking flex item.

**`scrollbar-color` sits on `body`, not on every scrolling box**, since the property inherits: one
declaration reaches `.table-scroll`, `pre`, the narrow-viewport mermaid scroll, and the document
scrollbar. **`overscroll-behavior: contain` goes on every scroll container the sheet owns**
(`.table-scroll`, the mermaid overlay, narrow-viewport `pre.mermaid`, the conn-map sticky column), or
a scroll to an edge chains into the page behind it.

**`scrollbar-gutter: stable both-edges` sits on `html`, and nowhere else.** `body` centres against
the html content box, so a classic scrollbar on one edge only shifts the whole page left by half the
track: Chromium measured 72px left against 88px right at a 1440px window, a 16px track. A gutter
reserved on both edges takes the track out of the comparison and the two margins agree. It narrows the
frame by one track per edge, and centred body copy inside it loses that width on each side, so prose
runs slightly narrower than it otherwise would. **That cost is accepted**: symmetric margins are worth
a slightly narrower column, and the alternative is the half-track shift above. `--page-width` and
`--gutter` keep their values, so nothing else reinterprets the layout. **Do not compensate for the loss
in the width formula, and do not add a second gutter.**

**`--ring` is a token because the `img` hairline was the one color declared twice as a literal**: as a token it flips in print with the other overrides. Deliberately not a palette color (white at
10% over an arbitrary image is a translucent veil, not a hue), so its alpha-slash form doesn't match
`palette-check.py`'s token regex, leaving the parsed token count unaffected.

**The W3C CSS validator reports two errors, and both are the validator**: it flags `container-type`
and `@container` (a module its `css3` profile predates), which are the load-bearing `.scorecard`
zoom fix. **Do not delete them to make the validator quiet**: that trades a real rendering bug for a
green badge.
